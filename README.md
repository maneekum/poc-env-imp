# POC Environment Implementation

This directory contains a simplified version of the production GCP environment for learning and testing purposes.

## Architecture Overview

The POC environment replicates the key components of the staging environment with minimal resource allocation:

### Components Included:
1. **VPC Network** - Simplified networking with basic subnets
2. **GKE Cluster** - Single cluster with minimal node pools
3. **Istio/ASM** - Service mesh configuration
4. **Load Balancers** - Basic internal/external load balancing
5. **PSC Services** - Private Service Connect for database connectivity

### Key Changes for POC:
- Reduced to single GKE cluster instead of two
- Minimal node pool configurations (1-2 nodes max)
- Simplified networking (fewer subnets)
- Basic PSC setup
- Dummy certificates and secrets
- Free-tier compatible resource sizing

## Directory Structure

```
poc-env-implementation/
├── gcp-infra/           # GKE cluster infrastructure
├── gcp-shared-services/ # VPC, Load Balancers, PSC services
├── gcp-acm/            # Istio/ASM configurations
└── README.md           # This file
```

## Deployment Order

1. Deploy VPC and shared services
2. Deploy GKE infrastructure
3. Deploy ACM/Istio configurations

## Prerequisites

- GCP Project with billing enabled
- Terraform installed
- kubectl installed
- gcloud CLI configured

## Important Notes

- All sensitive data has been replaced with dummy values
- Resource names have been changed to avoid conflicts
- This is for learning purposes only - not for production use