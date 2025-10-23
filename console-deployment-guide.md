# Console/gcloud Deployment Guide

This guide shows how to deploy the POC environment using GCP Console and gcloud commands instead of Terraform.

## Prerequisites

1. **Install gcloud CLI**
2. **Authenticate**: `gcloud auth login`
3. **Set up projects** (follow project-structure.md first)

## Step 1: Create Shared VPC Network

### Via Console:
1. Go to **VPC networks** → **Create VPC network**
2. Name: `poc-vpc`
3. Subnet creation mode: **Custom**
4. Add subnets:
   - **Main subnet**: `poc-subnet-us-central1-01`, `10.0.1.0/24`, `us-central1`
   - **Proxy subnet**: `poc-proxy-subnet-us-central1`, `10.0.2.0/25`, `us-central1`, Purpose: **Regional Managed Proxy**
   - **PSC subnet 1**: `poc-psc-subnet-us-central1-01`, `10.0.3.0/28`, `us-central1`, Purpose: **Private Service Connect**
   - **PSC subnet 2**: `poc-psc-subnet-us-central1-02`, `10.0.3.16/28`, `us-central1`, Purpose: **Private Service Connect**
   - **Serverless subnet**: `poc-serverless-connector-subnet`, `10.0.4.0/28`, `us-central1`

### Via gcloud:
```bash
# Create VPC
gcloud compute networks create poc-vpc \
    --subnet-mode=custom \
    --project=poc-host-project

# Create main subnet with secondary ranges
gcloud compute networks subnets create poc-subnet-us-central1-01 \
    --network=poc-vpc \
    --range=10.0.1.0/24 \
    --region=us-central1 \
    --secondary-range=pods=10.0.8.0/22,services=10.0.12.0/22,pods-cluster2=10.0.20.0/22,services-cluster2=10.0.24.0/22 \
    --enable-private-ip-google-access \
    --project=poc-host-project

# Create proxy subnet
gcloud compute networks subnets create poc-proxy-subnet-us-central1 \
    --network=poc-vpc \
    --range=10.0.2.0/25 \
    --region=us-central1 \
    --purpose=REGIONAL_MANAGED_PROXY \
    --role=ACTIVE \
    --project=poc-host-project

# Create PSC subnets
gcloud compute networks subnets create poc-psc-subnet-us-central1-01 \
    --network=poc-vpc \
    --range=10.0.3.0/28 \
    --region=us-central1 \
    --purpose=PRIVATE_SERVICE_CONNECT \
    --project=poc-host-project

gcloud compute networks subnets create poc-psc-subnet-us-central1-02 \
    --network=poc-vpc \
    --range=10.0.3.16/28 \
    --region=us-central1 \
    --purpose=PRIVATE_SERVICE_CONNECT \
    --project=poc-host-project

# Create serverless connector subnet
gcloud compute networks subnets create poc-serverless-connector-subnet \
    --network=poc-vpc \
    --range=10.0.4.0/28 \
    --region=us-central1 \
    --enable-private-ip-google-access \
    --project=poc-host-project
```

## Step 2: Create Cloud Router and NAT

```bash
# Create Cloud Router
gcloud compute routers create poc-router-us-central1-01 \
    --network=poc-vpc \
    --region=us-central1 \
    --asn=65001 \
    --project=poc-host-project

# Create NAT IP
gcloud compute addresses create poc-nat-ip-us-central1-01 \
    --region=us-central1 \
    --project=poc-host-project

# Create Cloud NAT
gcloud compute routers nats create poc-nat-us-central1-01 \
    --router=poc-router-us-central1-01 \
    --region=us-central1 \
    --nat-external-ip-pool=poc-nat-ip-us-central1-01 \
    --nat-all-subnet-ip-ranges \
    --auto-allocate-nat-external-ips \
    --project=poc-host-project
```

## Step 3: Create Firewall Rules

```bash
# Allow internal traffic
gcloud compute firewall-rules create poc-allow-internal \
    --network=poc-vpc \
    --allow=tcp:0-65535,udp:0-65535,icmp \
    --source-ranges=10.0.0.0/8 \
    --project=poc-host-project

# Allow SSH from IAP
gcloud compute firewall-rules create poc-allow-ssh \
    --network=poc-vpc \
    --allow=tcp:22 \
    --source-ranges=35.235.240.0/20 \
    --target-tags=ssh \
    --project=poc-host-project

# Allow health checks
gcloud compute firewall-rules create poc-allow-health-checks \
    --network=poc-vpc \
    --allow=tcp \
    --source-ranges=35.191.0.0/16,130.211.0.0/22 \
    --target-tags=http-server,https-server \
    --project=poc-host-project
```

## Step 4: Create GKE Clusters

### Cluster 1:
```bash
gcloud container clusters create poc-service-project-poc-gke-us-central1-01-poc \
    --project=poc-service-project \
    --zone=us-central1-a \
    --network=projects/poc-host-project/global/networks/poc-vpc \
    --subnetwork=projects/poc-host-project/regions/us-central1/subnetworks/poc-subnet-us-central1-01 \
    --cluster-secondary-range-name=pods \
    --services-secondary-range-name=services \
    --enable-private-nodes \
    --master-ipv4-cidr=10.0.0.0/28 \
    --enable-ip-alias \
    --enable-autoscaling \
    --min-nodes=1 \
    --max-nodes=3 \
    --enable-autorepair \
    --enable-autoupgrade \
    --machine-type=e2-standard-2 \
    --disk-size=50GB \
    --disk-type=pd-standard \
    --preemptible \
    --enable-shielded-nodes \
    --enable-network-policy \
    --addons=HorizontalPodAutoscaling,HttpLoadBalancing,GcePersistentDiskCsiDriver \
    --workload-pool=poc-service-project.svc.id.goog \
    --enable-managed-prometheus \
    --logging=SYSTEM,WORKLOAD \
    --monitoring=SYSTEM
```

### Cluster 2:
```bash
gcloud container clusters create poc-service-project-poc-gke-us-central1-01-cluster2 \
    --project=poc-service-project \
    --zone=us-central1-b \
    --network=projects/poc-host-project/global/networks/poc-vpc \
    --subnetwork=projects/poc-host-project/regions/us-central1/subnetworks/poc-subnet-us-central1-01 \
    --cluster-secondary-range-name=pods-cluster2 \
    --services-secondary-range-name=services-cluster2 \
    --enable-private-nodes \
    --master-ipv4-cidr=10.0.1.0/28 \
    --enable-ip-alias \
    --enable-autoscaling \
    --min-nodes=1 \
    --max-nodes=2 \
    --enable-autorepair \
    --enable-autoupgrade \
    --machine-type=e2-standard-2 \
    --disk-size=50GB \
    --disk-type=pd-standard \
    --preemptible \
    --enable-shielded-nodes \
    --enable-network-policy \
    --addons=HorizontalPodAutoscaling,HttpLoadBalancing,GcePersistentDiskCsiDriver \
    --workload-pool=poc-service-project.svc.id.goog \
    --enable-managed-prometheus \
    --logging=SYSTEM,WORKLOAD \
    --monitoring=SYSTEM
```

## Step 5: Create Mock Database for PSC

```bash
# Create mock database VM
gcloud compute instances create poc-mock-database \
    --project=poc-service-project \
    --zone=us-central1-a \
    --machine-type=e2-micro \
    --network-interface=network-tier=PREMIUM,subnet=projects/poc-host-project/regions/us-central1/subnetworks/poc-subnet-us-central1-01,private-network-ip=10.0.1.100 \
    --maintenance-policy=MIGRATE \
    --provisioning-model=STANDARD \
    --tags=mock-database \
    --image=debian-11 \
    --image-project=debian-cloud \
    --boot-disk-size=10GB \
    --boot-disk-type=pd-standard \
    --metadata=startup-script='#!/bin/bash
apt-get update
apt-get install -y nginx
echo "Mock Database Service - $(hostname)" > /var/www/html/index.html
systemctl start nginx
systemctl enable nginx'
```

## Step 6: Create PSC Service

```bash
# Create health check
gcloud compute health-checks create http poc-psc-health-check \
    --project=poc-host-project \
    --port=80 \
    --request-path=/ \
    --check-interval=10s \
    --timeout=5s \
    --healthy-threshold=2 \
    --unhealthy-threshold=3

# Create instance group
gcloud compute instance-groups unmanaged create poc-mock-db-group \
    --project=poc-service-project \
    --zone=us-central1-a

gcloud compute instance-groups unmanaged add-instances poc-mock-db-group \
    --project=poc-service-project \
    --zone=us-central1-a \
    --instances=poc-mock-database

gcloud compute instance-groups unmanaged set-named-ports poc-mock-db-group \
    --project=poc-service-project \
    --zone=us-central1-a \
    --named-ports=http:80

# Create backend service
gcloud compute backend-services create poc-psc-backend \
    --project=poc-host-project \
    --region=us-central1 \
    --health-checks=poc-psc-health-check \
    --load-balancing-scheme=INTERNAL_MANAGED \
    --protocol=HTTP

gcloud compute backend-services add-backend poc-psc-backend \
    --project=poc-host-project \
    --region=us-central1 \
    --instance-group=projects/poc-service-project/zones/us-central1-a/instanceGroups/poc-mock-db-group

# Create forwarding rule
gcloud compute forwarding-rules create poc-psc-forwarding-rule \
    --project=poc-host-project \
    --region=us-central1 \
    --load-balancing-scheme=INTERNAL_MANAGED \
    --network=poc-vpc \
    --subnet=poc-subnet-us-central1-01 \
    --address=10.0.1.200 \
    --ports=80 \
    --backend-service=poc-psc-backend

# Create service attachment
gcloud compute service-attachments create poc-psc-service-attachment \
    --project=poc-host-project \
    --region=us-central1 \
    --producer-forwarding-rule=poc-psc-forwarding-rule \
    --connection-preference=ACCEPT_AUTOMATIC \
    --nat-subnets=poc-psc-subnet-us-central1-01
```

## Step 7: Create VPC Connector

```bash
# Create VPC connector
gcloud compute networks vpc-access connectors create poc-vpc-connector \
    --project=poc-serverless-project \
    --region=us-central1 \
    --subnet=projects/poc-host-project/regions/us-central1/subnetworks/poc-serverless-connector-subnet \
    --min-throughput=200 \
    --max-throughput=300
```

## Step 8: Create Load Balancer with NEGs

```bash
# Create global IP
gcloud compute addresses create poc-external-lb-ip \
    --project=poc-host-project \
    --global

# Create NEGs
gcloud compute network-endpoint-groups create poc-cluster1-neg \
    --project=poc-service-project \
    --zone=us-central1-a \
    --network=projects/poc-host-project/global/networks/poc-vpc \
    --subnet=projects/poc-host-project/regions/us-central1/subnetworks/poc-subnet-us-central1-01 \
    --default-port=80

gcloud compute network-endpoint-groups create poc-cluster2-neg \
    --project=poc-service-project \
    --zone=us-central1-b \
    --network=projects/poc-host-project/global/networks/poc-vpc \
    --subnet=projects/poc-host-project/regions/us-central1/subnetworks/poc-subnet-us-central1-01 \
    --default-port=80

# Create health check
gcloud compute health-checks create http poc-health-check \
    --project=poc-host-project \
    --port=80 \
    --request-path=/healthz

# Create backend services
gcloud compute backend-services create poc-cluster1-backend \
    --project=poc-host-project \
    --global \
    --health-checks=poc-health-check \
    --protocol=HTTP \
    --port-name=http

gcloud compute backend-services create poc-cluster2-backend \
    --project=poc-host-project \
    --global \
    --health-checks=poc-health-check \
    --protocol=HTTP \
    --port-name=http

# Add NEGs to backend services
gcloud compute backend-services add-backend poc-cluster1-backend \
    --project=poc-host-project \
    --global \
    --network-endpoint-group=projects/poc-service-project/zones/us-central1-a/networkEndpointGroups/poc-cluster1-neg \
    --network-endpoint-group-zone=us-central1-a \
    --balancing-mode=RATE \
    --max-rate=100

gcloud compute backend-services add-backend poc-cluster2-backend \
    --project=poc-host-project \
    --global \
    --network-endpoint-group=projects/poc-service-project/zones/us-central1-b/networkEndpointGroups/poc-cluster2-neg \
    --network-endpoint-group-zone=us-central1-b \
    --balancing-mode=RATE \
    --max-rate=100

# Create URL map (basic - traffic splitting via console)
gcloud compute url-maps create poc-url-map \
    --project=poc-host-project \
    --default-service=poc-cluster1-backend

# Create SSL certificate
gcloud compute ssl-certificates create poc-ssl-cert \
    --project=poc-host-project \
    --domains=poc-app.example.com \
    --global

# Create HTTPS proxy
gcloud compute target-https-proxies create poc-https-proxy \
    --project=poc-host-project \
    --ssl-certificates=poc-ssl-cert \
    --url-map=poc-url-map

# Create forwarding rule
gcloud compute forwarding-rules create poc-https-forwarding-rule \
    --project=poc-host-project \
    --global \
    --target-https-proxy=poc-https-proxy \
    --address=poc-external-lb-ip \
    --ports=443
```

## Step 9: Deploy Applications

```bash
# Get cluster credentials
gcloud container clusters get-credentials poc-service-project-poc-gke-us-central1-01-poc \
    --zone=us-central1-a \
    --project=poc-service-project

gcloud container clusters get-credentials poc-service-project-poc-gke-us-central1-01-cluster2 \
    --zone=us-central1-b \
    --project=poc-service-project

# Deploy to cluster 1
kubectl config use-context gke_poc-service-project_us-central1-a_poc-service-project-poc-gke-us-central1-01-poc
kubectl apply -k gcp-acm/poc/
kubectl apply -f sample-app/deployment.yaml

# Deploy to cluster 2
kubectl config use-context gke_poc-service-project_us-central1-b_poc-service-project-poc-gke-us-central1-01-cluster2
kubectl apply -k gcp-acm/poc/
kubectl apply -f sample-app/cluster2-deployment.yaml
```

## Step 10: Update NEG Endpoints

```bash
# Get ingress gateway IPs and update NEGs
CLUSTER1_IP=$(kubectl get svc istio-ingressgateway -n poc-gateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
CLUSTER2_IP=$(kubectl get svc istio-ingressgateway -n poc-gateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

gcloud compute network-endpoint-groups update poc-cluster1-neg \
    --project=poc-service-project \
    --zone=us-central1-a \
    --add-endpoint=ip=$CLUSTER1_IP,port=80

gcloud compute network-endpoint-groups update poc-cluster2-neg \
    --project=poc-service-project \
    --zone=us-central1-b \
    --add-endpoint=ip=$CLUSTER2_IP,port=80
```

## Verification Commands

```bash
# Test external access
curl -H "Host: poc-app.example.com" http://$(gcloud compute addresses describe poc-external-lb-ip --global --project=poc-host-project --format="value(address)")

# Test PSC connectivity
gcloud compute ssh poc-mock-database --project=poc-service-project --zone=us-central1-a --command="curl http://10.0.1.200"

# Test VPC connector
gcloud functions call poc-vpc-test-function --project=poc-serverless-project --region=us-central1
```

This guide provides the complete console/gcloud deployment process matching your production architecture with shared VPC, separate projects, NEGs, and PSC connectivity.

## Cleanup - IMPORTANT!

### Quick Cleanup (Automated)
```bash
# Make script executable
chmod +x cleanup-script.sh

# Run cleanup script
./cleanup-script.sh
```

### Manual Cleanup Steps
If you prefer manual cleanup, follow these steps in order:

```bash
# 1. Delete GKE clusters (most expensive)
gcloud container clusters delete poc-service-project-poc-gke-us-central1-01-poc --zone=us-central1-a --project=poc-service-project
gcloud container clusters delete poc-service-project-poc-gke-us-central1-01-cluster2 --zone=us-central1-b --project=poc-service-project

# 2. Delete Cloud Functions
gcloud functions delete poc-vpc-test-function --region=us-central1 --project=poc-serverless-project

# 3. Delete VPC Connector
gcloud compute networks vpc-access connectors delete poc-vpc-connector --region=us-central1 --project=poc-serverless-project

# 4. Delete Load Balancer
gcloud compute forwarding-rules delete poc-https-forwarding-rule --global --project=poc-host-project
gcloud compute backend-services delete poc-cluster1-backend --global --project=poc-host-project
gcloud compute backend-services delete poc-cluster2-backend --global --project=poc-host-project

# 5. Delete VMs
gcloud compute instances delete poc-mock-database --zone=us-central1-a --project=poc-service-project

# 6. Delete networking (last)
gcloud compute networks delete poc-vpc --project=poc-host-project
```

### Cost Monitoring
```bash
# Check current costs
gcloud billing budgets list

# List all compute resources
gcloud compute instances list --project=poc-service-project
gcloud container clusters list --project=poc-service-project
```

⚠️ **CRITICAL**: Run cleanup immediately after testing to avoid unnecessary charges!