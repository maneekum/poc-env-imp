# Cost Monitoring and Billing Alerts

## 💰 Expected POC Costs

### Daily Cost Breakdown:
- **GKE Clusters (2)**: ~$2-4/day (preemptible nodes)
- **Load Balancer**: ~$0.50/day
- **VPC/Networking**: ~$0.25/day
- **Cloud Functions**: ~$0.10/day
- **Storage**: ~$0.05/day
- **Total**: ~$3-5/day

### Cost Optimization Tips:
1. **Use preemptible nodes** (60-80% savings)
2. **Delete clusters when not testing** (biggest cost)
3. **Use e2-standard-2** instead of larger machines
4. **Clean up immediately after testing**

## 🚨 Billing Alerts Setup

### Create Budget Alert:
```bash
# Create billing budget
gcloud billing budgets create \
    --billing-account=BILLING_ACCOUNT_ID \
    --display-name="POC Environment Budget" \
    --budget-amount=50 \
    --threshold-rule=percent=50,basis=CURRENT_SPEND \
    --threshold-rule=percent=90,basis=CURRENT_SPEND \
    --threshold-rule=percent=100,basis=CURRENT_SPEND
```

### Email Notifications:
1. Go to **Billing → Budgets & alerts**
2. Create budget: $50/month
3. Set alerts at 50%, 90%, 100%
4. Add your email for notifications

## 📊 Cost Monitoring Commands

### Check Current Costs:
```bash
# List all billable resources
gcloud compute instances list --project=poc-service-project
gcloud container clusters list --project=poc-service-project
gcloud compute forwarding-rules list --project=poc-host-project
gcloud functions list --project=poc-serverless-project

# Check billing
gcloud billing accounts list
gcloud billing budgets list --billing-account=BILLING_ACCOUNT_ID
```

### Daily Cost Check:
```bash
# Quick resource count
echo "=== POC Resource Summary ==="
echo "GKE Clusters: $(gcloud container clusters list --project=poc-service-project --format='value(name)' | wc -l)"
echo "Compute VMs: $(gcloud compute instances list --project=poc-service-project --format='value(name)' | wc -l)"
echo "Load Balancers: $(gcloud compute forwarding-rules list --project=poc-host-project --format='value(name)' | wc -l)"
echo "Cloud Functions: $(gcloud functions list --project=poc-serverless-project --format='value(name)' | wc -l)"
```

## ⚠️ Cost Alerts

### High Cost Resources:
1. **GKE Clusters** - Delete when not in use
2. **Load Balancers** - $18/month each if left running
3. **Persistent Disks** - Delete unused disks
4. **NAT Gateway** - $45/month if left running

### Emergency Shutdown:
```bash
# Stop all GKE clusters (preserves data)
gcloud container clusters resize poc-service-project-poc-gke-us-central1-01-poc --num-nodes=0 --zone=us-central1-a --project=poc-service-project
gcloud container clusters resize poc-service-project-poc-gke-us-central1-01-cluster2 --num-nodes=0 --zone=us-central1-b --project=poc-service-project

# Or delete completely
gcloud container clusters delete poc-service-project-poc-gke-us-central1-01-poc --zone=us-central1-a --project=poc-service-project --quiet
gcloud container clusters delete poc-service-project-poc-gke-us-central1-01-cluster2 --zone=us-central1-b --project=poc-service-project --quiet
```

## 📈 Billing Dashboard

### Key Metrics to Monitor:
1. **Daily spend trend**
2. **Service breakdown** (Compute Engine, GKE, Networking)
3. **Project-wise costs**
4. **Resource utilization**

### Access Billing:
- **Console**: [console.cloud.google.com/billing](https://console.cloud.google.com/billing)
- **Reports**: Billing → Reports → Filter by projects
- **Budgets**: Billing → Budgets & alerts

## 🛡️ Cost Protection

### Automatic Shutdowns:
Create Cloud Function to auto-shutdown resources:
```bash
# Example: Auto-shutdown at 6 PM daily
gcloud scheduler jobs create http auto-shutdown-poc \
    --schedule="0 18 * * *" \
    --uri="https://us-central1-poc-cicd-project.cloudfunctions.net/shutdown-poc" \
    --http-method=POST \
    --project=poc-cicd-project
```

### Project Deletion:
**Nuclear option** - Delete entire projects:
```bash
gcloud projects delete poc-host-project
gcloud projects delete poc-service-project
gcloud projects delete poc-serverless-project
gcloud projects delete poc-cicd-project
```

## 📋 Daily Checklist

### Before Starting POC:
- [ ] Set billing budget ($50/month)
- [ ] Enable billing alerts
- [ ] Note current billing amount

### During POC:
- [ ] Monitor resource usage
- [ ] Delete unused resources immediately
- [ ] Check billing dashboard daily

### After POC:
- [ ] Run cleanup script
- [ ] Verify all resources deleted
- [ ] Monitor billing for 48 hours
- [ ] Consider project deletion

**Remember**: GCP charges by the minute, so immediate cleanup saves money!