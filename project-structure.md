# POC Project Structure (Matching Production)

## Project Architecture

Based on your production setup, the POC uses this project structure:

### Projects Required:
1. **poc-host-project** - Shared VPC host project
2. **poc-service-project** - GKE clusters and services
3. **poc-serverless-project** - Cloud Functions and serverless services
4. **poc-cicd-project** - Cloud Build and CI/CD pipelines

### Project Mapping:
| Production | POC | Purpose |
|------------|-----|---------|
| sdg-sds-vpc-core-stg | poc-host-project | Shared VPC host |
| sdg-sds-stg | poc-service-project | GKE clusters |
| gcp-sdg-sds-serverless-stg | poc-serverless-project | Serverless functions |
| (build project) | poc-cicd-project | CI/CD pipelines |

## Setup Commands

### 1. Create Projects
```bash
# Create projects
gcloud projects create poc-host-project --name="POC Host Project"
gcloud projects create poc-service-project --name="POC Service Project"  
gcloud projects create poc-serverless-project --name="POC Serverless Project"
gcloud projects create poc-cicd-project --name="POC CI/CD Project"

# Link billing account (replace BILLING_ACCOUNT_ID)
gcloud billing projects link poc-host-project --billing-account=BILLING_ACCOUNT_ID
gcloud billing projects link poc-service-project --billing-account=BILLING_ACCOUNT_ID
gcloud billing projects link poc-serverless-project --billing-account=BILLING_ACCOUNT_ID
gcloud billing projects link poc-cicd-project --billing-account=BILLING_ACCOUNT_ID
```

### 2. Enable APIs
```bash
# Host project APIs
gcloud services enable compute.googleapis.com --project=poc-host-project
gcloud services enable servicenetworking.googleapis.com --project=poc-host-project

# Service project APIs  
gcloud services enable container.googleapis.com --project=poc-service-project
gcloud services enable compute.googleapis.com --project=poc-service-project
gcloud services enable mesh.googleapis.com --project=poc-service-project

# Serverless project APIs
gcloud services enable cloudfunctions.googleapis.com --project=poc-serverless-project
gcloud services enable vpcaccess.googleapis.com --project=poc-serverless-project
gcloud services enable compute.googleapis.com --project=poc-serverless-project

# CI/CD project APIs
gcloud services enable cloudbuild.googleapis.com --project=poc-cicd-project
gcloud services enable sourcerepo.googleapis.com --project=poc-cicd-project
```

### 3. Setup Shared VPC
```bash
# Enable shared VPC on host project
gcloud compute shared-vpc enable poc-host-project

# Associate service projects
gcloud compute shared-vpc associated-projects add poc-service-project --host-project=poc-host-project
gcloud compute shared-vpc associated-projects add poc-serverless-project --host-project=poc-host-project
```

### 4. Setup IAM Permissions
```bash
# Get project numbers
HOST_PROJECT_NUMBER=$(gcloud projects describe poc-host-project --format="value(projectNumber)")
SERVICE_PROJECT_NUMBER=$(gcloud projects describe poc-service-project --format="value(projectNumber)")
SERVERLESS_PROJECT_NUMBER=$(gcloud projects describe poc-serverless-project --format="value(projectNumber)")

# Grant GKE service account permissions
gcloud projects add-iam-policy-binding poc-host-project \
    --member="serviceAccount:service-${SERVICE_PROJECT_NUMBER}@container-engine-robot.iam.gserviceaccount.com" \
    --role="roles/compute.networkUser"

gcloud projects add-iam-policy-binding poc-host-project \
    --member="serviceAccount:service-${SERVICE_PROJECT_NUMBER}@container-engine-robot.iam.gserviceaccount.com" \
    --role="roles/compute.securityAdmin"

# Grant serverless service account permissions
gcloud projects add-iam-policy-binding poc-host-project \
    --member="serviceAccount:service-${SERVERLESS_PROJECT_NUMBER}@gcf-admin-robot.iam.gserviceaccount.com" \
    --role="roles/compute.networkUser"
```