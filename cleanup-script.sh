#!/bin/bash

# POC Environment Cleanup Script
# Run this script to delete all POC resources and avoid unnecessary billing

set -e

echo "🧹 Starting POC Environment Cleanup..."

# Set project variables
HOST_PROJECT="poc-host-project"
SERVICE_PROJECT="poc-service-project"
SERVERLESS_PROJECT="poc-serverless-project"
CICD_PROJECT="poc-cicd-project"

# Function to check if resource exists
resource_exists() {
    gcloud $1 describe $2 --project=$3 $4 &>/dev/null
}

echo "📋 Step 1: Delete Kubernetes Resources"
# Get cluster credentials and delete k8s resources
if resource_exists "container clusters" "poc-service-project-poc-gke-us-central1-01-poc" "$SERVICE_PROJECT" "--zone=us-central1-a"; then
    gcloud container clusters get-credentials poc-service-project-poc-gke-us-central1-01-poc --zone=us-central1-a --project=$SERVICE_PROJECT
    kubectl delete -k gcp-acm/poc/ --ignore-not-found=true
    kubectl delete -f sample-app/deployment.yaml --ignore-not-found=true
fi

if resource_exists "container clusters" "poc-service-project-poc-gke-us-central1-01-cluster2" "$SERVICE_PROJECT" "--zone=us-central1-b"; then
    gcloud container clusters get-credentials poc-service-project-poc-gke-us-central1-01-cluster2 --zone=us-central1-b --project=$SERVICE_PROJECT
    kubectl delete -f sample-app/deployment.yaml --ignore-not-found=true
    kubectl delete -f sample-app/cluster2-deployment.yaml --ignore-not-found=true
fi

echo "🔥 Step 2: Delete GKE Clusters"
gcloud container clusters delete poc-service-project-poc-gke-us-central1-01-poc --zone=us-central1-a --project=$SERVICE_PROJECT --quiet || true
gcloud container clusters delete poc-service-project-poc-gke-us-central1-01-cluster2 --zone=us-central1-b --project=$SERVICE_PROJECT --quiet || true

echo "☁️ Step 3: Delete Cloud Functions and VPC Connector"
gcloud functions delete poc-vpc-test-function --region=us-central1 --project=$SERVERLESS_PROJECT --quiet || true
gcloud compute networks vpc-access connectors delete poc-vpc-connector --region=us-central1 --project=$SERVERLESS_PROJECT --quiet || true
gsutil rm -r gs://${SERVERLESS_PROJECT}-poc-functions || true

echo "🌐 Step 4: Delete Load Balancer Components"
gcloud compute forwarding-rules delete poc-https-forwarding-rule --global --project=$HOST_PROJECT --quiet || true
gcloud compute forwarding-rules delete poc-http-forwarding-rule --global --project=$HOST_PROJECT --quiet || true
gcloud compute target-https-proxies delete poc-https-proxy --project=$HOST_PROJECT --quiet || true
gcloud compute target-http-proxies delete poc-http-proxy --project=$HOST_PROJECT --quiet || true
gcloud compute ssl-certificates delete poc-ssl-cert --project=$HOST_PROJECT --quiet || true
gcloud compute url-maps delete poc-url-map --project=$HOST_PROJECT --quiet || true
gcloud compute url-maps delete poc-redirect-url-map --project=$HOST_PROJECT --quiet || true
gcloud compute backend-services delete poc-cluster1-backend --global --project=$HOST_PROJECT --quiet || true
gcloud compute backend-services delete poc-cluster2-backend --global --project=$HOST_PROJECT --quiet || true
gcloud compute health-checks delete poc-health-check --project=$HOST_PROJECT --quiet || true
gcloud compute addresses delete poc-external-lb-ip --global --project=$HOST_PROJECT --quiet || true

echo "🔗 Step 5: Delete NEGs"
gcloud compute network-endpoint-groups delete poc-cluster1-neg --zone=us-central1-a --project=$SERVICE_PROJECT --quiet || true
gcloud compute network-endpoint-groups delete poc-cluster2-neg --zone=us-central1-b --project=$SERVICE_PROJECT --quiet || true

echo "🔒 Step 6: Delete PSC Resources"
gcloud compute service-attachments delete poc-psc-service-attachment --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute forwarding-rules delete poc-psc-forwarding-rule --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute backend-services delete poc-psc-backend --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute health-checks delete poc-psc-health-check --project=$HOST_PROJECT --quiet || true
gcloud compute instance-groups unmanaged delete poc-mock-db-group --zone=us-central1-a --project=$SERVICE_PROJECT --quiet || true
gcloud compute instances delete poc-mock-database --zone=us-central1-a --project=$SERVICE_PROJECT --quiet || true

echo "🌍 Step 7: Delete Networking Resources"
gcloud compute routers nats delete poc-nat-us-central1-01 --router=poc-router-us-central1-01 --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute addresses delete poc-nat-ip-us-central1-01 --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute routers delete poc-router-us-central1-01 --region=us-central1 --project=$HOST_PROJECT --quiet || true

echo "🛡️ Step 8: Delete Firewall Rules"
gcloud compute firewall-rules delete poc-allow-internal --project=$HOST_PROJECT --quiet || true
gcloud compute firewall-rules delete poc-allow-ssh --project=$HOST_PROJECT --quiet || true
gcloud compute firewall-rules delete poc-allow-health-checks --project=$HOST_PROJECT --quiet || true

echo "🏗️ Step 9: Delete VPC and Subnets"
gcloud compute networks subnets delete poc-subnet-us-central1-01 --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute networks subnets delete poc-proxy-subnet-us-central1 --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute networks subnets delete poc-psc-subnet-us-central1-01 --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute networks subnets delete poc-psc-subnet-us-central1-02 --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute networks subnets delete poc-serverless-connector-subnet --region=us-central1 --project=$HOST_PROJECT --quiet || true
gcloud compute networks delete poc-vpc --project=$HOST_PROJECT --quiet || true

echo "📦 Step 10: Delete Container Images"
gcloud container images delete gcr.io/$SERVICE_PROJECT/poc-app --force-delete-tags --quiet || true

echo "🗑️ Step 11: Delete Projects (Optional)"
echo "⚠️  WARNING: This will delete entire projects and all data!"
read -p "Do you want to delete all POC projects? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Deleting projects..."
    gcloud projects delete $HOST_PROJECT --quiet || true
    gcloud projects delete $SERVICE_PROJECT --quiet || true
    gcloud projects delete $SERVERLESS_PROJECT --quiet || true
    gcloud projects delete $CICD_PROJECT --quiet || true
    echo "✅ All projects deleted"
else
    echo "ℹ️  Projects preserved. You can delete them manually later if needed."
fi

echo "✅ POC Environment Cleanup Complete!"
echo "💰 All billable resources have been deleted to avoid unnecessary charges."
echo ""
echo "📊 To verify cleanup, check:"
echo "   - GCP Console → Billing → Reports"
echo "   - gcloud compute instances list --project=$SERVICE_PROJECT"
echo "   - gcloud container clusters list --project=$SERVICE_PROJECT"