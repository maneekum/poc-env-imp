# POC Environment Deployment Guide

This guide walks you through deploying the POC environment to learn GKE, Istio, ASM, and load balancing.

## Prerequisites

1. **GCP Project Setup** (Follow project-structure.md first):
   - Create 4 projects: poc-host-project, poc-service-project, poc-serverless-project, poc-cicd-project
   - Enable billing on all projects
   - Setup shared VPC and IAM permissions
   - Enable required APIs per project

2. **Tools Installation**:
   - Install Terraform (>= 1.0)
   - Install gcloud CLI
   - Install kubectl
   - Configure gcloud authentication

3. **Terraform State Bucket**:
   ```bash
   gsutil mb gs://your-poc-terraform-state-bucket
   gsutil versioning set on gs://your-poc-terraform-state-bucket
   ```

## Configuration Updates

Before deploying, update the following files with your project details:

1. **Update project IDs** in all `terraform.tfvars` files:
   - Replace `poc-host-project` with your host project ID
   - Replace `poc-service-project` with your service project ID
   - Replace `poc-serverless-project` with your serverless project ID
   - Replace `poc-terraform-state-bucket` with your bucket name

2. **Update domain names** in Istio configurations:
   - Replace `poc-app.example.com` with your domain

## Deployment Steps

### Step 1: Deploy VPC Infrastructure

```bash
cd gcp-shared-services/vpc/environment/poc
terraform init
terraform plan
terraform apply
```

### Step 2: Deploy PSC Service

```bash
cd ../../../psc-service/environment/poc
terraform init
terraform plan
terraform apply
```

### Step 3: Deploy VPC Connector

```bash
cd ../../../vpc-connector/environment/poc
terraform init
terraform plan
terraform apply
```

### Step 4: Deploy GKE Cluster 1

```bash
cd ../../../../gcp-infra/environment/poc
terraform init
terraform plan
terraform apply
```

### Step 5: Deploy GKE Cluster 2

```bash
cd ../poc-cluster2
terraform init
terraform plan
terraform apply
```

### Step 6: Configure kubectl for both clusters

```bash
# Cluster 1
gcloud container clusters get-credentials poc-service-project-poc-gke-us-central1-01-poc \
  --region us-central1 \
  --project poc-service-project

# Cluster 2
gcloud container clusters get-credentials poc-service-project-poc-gke-us-central1-01-cluster2 \
  --region us-central1 \
  --project poc-service-project

# Set cluster 1 as default context
kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-poc
```

### Step 7: Deploy ACM/Istio Configurations

```bash
cd ../../../gcp-acm/poc
kubectl apply -k .
```

### Step 8: Deploy Sample Applications

```bash
cd ../../sample-app
# Deploy v1 to cluster 1
kubectl apply -f deployment.yaml

# Switch to cluster 2 and deploy v2
kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-cluster2
kubectl apply -f deployment.yaml  # Create namespaces first
kubectl apply -f cluster2-deployment.yaml

# Switch back to cluster 1
kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-poc
```

### Step 9: Update NEG Endpoints

```bash
# Get ingress gateway IPs
CLUSTER1_IP=$(kubectl get svc istio-ingressgateway -n poc-gateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-cluster2
CLUSTER2_IP=$(kubectl get svc istio-ingressgateway -n poc-gateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# Update NEGs
gcloud compute network-endpoint-groups update poc-cluster1-neg \
  --zone=us-central1-a \
  --project=poc-service-project \
  --add-endpoint=ip=$CLUSTER1_IP,port=80

gcloud compute network-endpoint-groups update poc-cluster2-neg \
  --zone=us-central1-b \
  --project=poc-service-project \
  --add-endpoint=ip=$CLUSTER2_IP,port=80
```

### Step 6: Deploy Load Balancer (Optional)

```bash
cd ../gcp-shared-services/load-balancer/environment/poc
terraform init
terraform plan
terraform apply
```

## Verification

### Check Cluster Status
```bash
kubectl get nodes
kubectl get pods -A
```

### Check Istio Installation
```bash
kubectl get pods -n istio-system
kubectl get gateway -n poc-gateway
kubectl get virtualservice -n poc-gateway
```

### Check Application
```bash
kubectl get pods -n poc-app
kubectl get svc -n poc-app
```

### Access Application
```bash
# Get ingress gateway external IP
kubectl get svc istio-ingressgateway -n poc-gateway

# Test application (replace IP with actual external IP)
curl -H "Host: poc-app.example.com" http://EXTERNAL_IP/
```

## Learning Exercises

### 1. Traffic Switching Between Clusters
```bash
# Test traffic splitting
kubectl apply -f gcp-acm/poc/istio/traffic-splitting.yaml

# Test with canary header
curl -H "Host: poc-app.example.com" -H "canary: true" http://EXTERNAL_IP/

# Test normal traffic (90/10 split)
curl -H "Host: poc-app.example.com" http://EXTERNAL_IP/
```

### 2. PSC Connectivity Test
```bash
# Test PSC endpoint from cluster
kubectl run test-pod --image=curlimages/curl -it --rm -- curl http://10.0.1.200

# Test from Cloud Function
curl https://us-central1-poc-service-project.cloudfunctions.net/poc-vpc-test-function
```

### 3. Multi-Cluster Service Mesh
- Configure cross-cluster service discovery
- Test service-to-service communication
- Implement cross-cluster load balancing

### 4. Istio Gateway Migration
- Move ingress gateway from cluster 1 to cluster 2
- Test traffic routing during migration
- Implement blue-green deployment

### 5. Serverless Integration
- Test VPC connector functionality
- Connect Cloud Functions to GKE services
- Implement hybrid serverless/container architecture

## Cleanup - CRITICAL for Cost Control!

### Automated Cleanup Script
```bash
# Use the cleanup script for complete resource deletion
chmod +x cleanup-script.sh
./cleanup-script.sh
```

### Manual Terraform Cleanup
To avoid charges, clean up resources when done:

```bash
# 1. Delete Kubernetes resources first
kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-poc
kubectl delete -k gcp-acm/poc/ --ignore-not-found=true
kubectl delete -f sample-app/deployment.yaml --ignore-not-found=true

kubectl config use-context gke_poc-service-project_us-central1_poc-service-project-poc-gke-us-central1-01-cluster2
kubectl delete -f sample-app/deployment.yaml --ignore-not-found=true
kubectl delete -f sample-app/cluster2-deployment.yaml --ignore-not-found=true

# 2. Destroy Terraform resources (in reverse order)
cd gcp-shared-services/load-balancer/environment/poc
terraform destroy -auto-approve

cd ../../../../gcp-infra/environment/poc-cluster2
terraform destroy -auto-approve

cd ../poc
terraform destroy -auto-approve

cd ../../../gcp-shared-services/vpc-connector/environment/poc
terraform destroy -auto-approve

cd ../../../psc-service/environment/poc
terraform destroy -auto-approve

cd ../../../vpc/environment/poc
terraform destroy -auto-approve
```

### Verify Cleanup
```bash
# Check no resources remain
gcloud compute instances list --project=poc-service-project
gcloud container clusters list --project=poc-service-project
gcloud compute networks list --project=poc-host-project

# Check billing
gcloud billing budgets list
```

### Emergency Cleanup
If Terraform fails, use the gcloud cleanup commands from cleanup-script.sh

⚠️ **IMPORTANT**: 
- GKE clusters are the most expensive - delete them first
- Run cleanup immediately after testing
- Monitor billing dashboard for 24-48 hours
- Consider deleting entire projects if no longer needed

## Troubleshooting

### Common Issues

1. **Istio Proxy Not Injected**:
   - Check namespace labels: `kubectl get ns poc-app --show-labels`
   - Restart pods: `kubectl rollout restart deployment/poc-app -n poc-app`

2. **Gateway Not Accessible**:
   - Check ingress gateway status: `kubectl get pods -n poc-gateway`
   - Verify service type: `kubectl get svc -n poc-gateway`

3. **Certificate Issues**:
   - Check managed certificate status: `kubectl describe managedcertificate -n poc-gateway`
   - Ensure domain points to load balancer IP

4. **Network Connectivity**:
   - Check firewall rules in GCP Console
   - Verify VPC peering and routing

## Cost Optimization

This POC is designed for minimal cost:
- Uses preemptible nodes
- Minimal node pool sizes
- Standard persistent disks
- Basic monitoring

Monitor your usage in GCP Console and adjust resources as needed.

## Next Steps

After completing the POC:
1. Study the original production configurations
2. Implement additional Istio features (retries, timeouts, etc.)
3. Add monitoring and alerting
4. Implement CI/CD pipelines
5. Scale up for production workloads