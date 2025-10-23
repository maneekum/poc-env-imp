#!/bin/bash

# Terraform POC Cleanup Script
# Destroys all Terraform-managed resources in correct order

set -e

echo "🧹 Starting Terraform POC Cleanup..."

# Function to run terraform destroy safely
terraform_destroy() {
    local dir=$1
    echo "🔥 Destroying resources in $dir"
    if [ -d "$dir" ]; then
        cd "$dir"
        if [ -f "terraform.tfstate" ] || [ -f ".terraform/terraform.tfstate" ]; then
            terraform destroy -auto-approve || echo "⚠️ Some resources in $dir may have failed to destroy"
        else
            echo "ℹ️ No Terraform state found in $dir, skipping..."
        fi
        cd - > /dev/null
    else
        echo "⚠️ Directory $dir not found, skipping..."
    fi
}

# Delete Kubernetes resources first
echo "📋 Step 1: Delete Kubernetes Resources"
if command -v kubectl &> /dev/null; then
    # Try to delete from both clusters
    kubectl config get-contexts | grep -q "poc-service-project" && {
        kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-poc 2>/dev/null || true
        kubectl delete -k gcp-acm/poc/ --ignore-not-found=true 2>/dev/null || true
        kubectl delete -f sample-app/deployment.yaml --ignore-not-found=true 2>/dev/null || true
        
        kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-cluster2 2>/dev/null || true
        kubectl delete -f sample-app/deployment.yaml --ignore-not-found=true 2>/dev/null || true
        kubectl delete -f sample-app/cluster2-deployment.yaml --ignore-not-found=true 2>/dev/null || true
    }
else
    echo "⚠️ kubectl not found, skipping Kubernetes cleanup"
fi

# Destroy Terraform resources in reverse dependency order
echo "🏗️ Step 2: Destroy Terraform Resources"

# Load balancer (depends on clusters)
terraform_destroy "gcp-shared-services/load-balancer/environment/poc"

# GKE clusters (most expensive - destroy first)
terraform_destroy "gcp-infra/environment/poc-cluster2"
terraform_destroy "gcp-infra/environment/poc"

# VPC connector (depends on VPC)
terraform_destroy "gcp-shared-services/vpc-connector/environment/poc"

# PSC service (depends on VPC)
terraform_destroy "gcp-shared-services/psc-service/environment/poc"

# VPC (base infrastructure - destroy last)
terraform_destroy "gcp-shared-services/vpc/environment/poc"

echo "🧽 Step 3: Clean Terraform State"
# Remove any remaining state files
find . -name "terraform.tfstate*" -delete 2>/dev/null || true
find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true

echo "📊 Step 4: Verification"
echo "Checking for remaining resources..."

# Check for remaining resources
PROJECTS=("poc-host-project" "poc-service-project" "poc-serverless-project")

for project in "${PROJECTS[@]}"; do
    echo "Checking project: $project"
    
    # Check compute instances
    INSTANCES=$(gcloud compute instances list --project=$project --format="value(name)" 2>/dev/null | wc -l)
    if [ "$INSTANCES" -gt 0 ]; then
        echo "⚠️ Found $INSTANCES compute instances in $project"
        gcloud compute instances list --project=$project
    fi
    
    # Check GKE clusters
    CLUSTERS=$(gcloud container clusters list --project=$project --format="value(name)" 2>/dev/null | wc -l)
    if [ "$CLUSTERS" -gt 0 ]; then
        echo "⚠️ Found $CLUSTERS GKE clusters in $project"
        gcloud container clusters list --project=$project
    fi
    
    # Check load balancers
    LBS=$(gcloud compute forwarding-rules list --project=$project --format="value(name)" 2>/dev/null | wc -l)
    if [ "$LBS" -gt 0 ]; then
        echo "⚠️ Found $LBS forwarding rules in $project"
        gcloud compute forwarding-rules list --project=$project
    fi
done

echo "✅ Terraform Cleanup Complete!"
echo ""
echo "💰 Cost Monitoring:"
echo "   - Check GCP Console → Billing → Reports"
echo "   - Monitor for 24-48 hours to ensure no charges"
echo ""
echo "🗑️ Optional: Delete entire projects to ensure zero cost:"
echo "   gcloud projects delete poc-host-project"
echo "   gcloud projects delete poc-service-project"
echo "   gcloud projects delete poc-serverless-project"
echo "   gcloud projects delete poc-cicd-project"