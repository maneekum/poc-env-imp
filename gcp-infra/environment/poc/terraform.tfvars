# POC GKE Cluster Configuration
cluster_suffix    = "-poc"
environment      = "poc"
vpc_environment  = "poc"
description      = "POC GKE cluster for learning Istio and ASM"

# Basic cluster settings
regional_cluster = true
zones           = ["us-central1-a"]
kubernetes_version = "1.29.7-gke.1104000"  # Use a stable version

# Networking
cluster_subnet                    = "poc-subnet-us-central1-01"
secondary_range_name_default_pods = "poc-subnet-us-central1-01-pods"
secondary_range_name_services     = "poc-subnet-us-central1-01-svcs"
master_ipv4_cidr_block           = "10.0.0.0/28"

# Master authorized networks - restrict as needed
master_authorized_networks = [
  {
    cidr_block   = "0.0.0.0/0"  # For POC only - restrict in production
    display_name = "POC Access"
  }
]

# Node pool configuration - minimal for POC
node_pools = [
  {
    name                        = "poc-nodepool"
    auto_repair                 = true
    autoscaling                 = true
    node_locations              = "us-central1-a"
    auto_upgrade                = true
    disk_size_gb                = 50
    disk_type                   = "pd-standard"  # Use standard disk for cost savings
    enable_integrity_monitoring = true
    enable_secure_boot          = true
    image_type                  = "COS_CONTAINERD"
    initial_node_count          = "1"
    machine_type                = "e2-standard-2"  # Smaller machine type for POC
    max_count                   = 3
    max_surge                   = 1
    max_unavailable             = 0
    min_count                   = 1
    preemptible                 = true  # Use preemptible for cost savings
    node_count                  = 1
    pod_range                   = "poc-subnet-us-central1-01-pods"
  }
]

node_pools_labels = {
  all = {}
  poc-nodepool = {
    environment = "poc"
    purpose     = "learning"
  }
}

node_pools_tags = {
  all = []
  poc-nodepool = []
}

node_pools_oauth_scopes = {
  all = [
    "https://www.googleapis.com/auth/cloud-platform"
  ]
  poc-nodepool = [
    "https://www.googleapis.com/auth/cloud-platform"
  ]
}

# Cluster features
enable_vertical_pod_autoscaling = false
horizontal_pod_autoscaling     = true
http_load_balancing           = true
network_policy               = true
network_policy_provider      = "CALICO"
datapath_provider           = "ADVANCED_DATAPATH"

# Maintenance window
maintenance_start_time = "03:00"
maintenance_end_time   = "07:00"
maintenance_exclusions = []

# Monitoring and logging
logging_service               = "logging.googleapis.com/kubernetes"
logging_enabled_components    = ["SYSTEM_COMPONENTS", "WORKLOADS"]
monitoring_service           = "monitoring.googleapis.com/kubernetes"
monitoring_enabled_components = ["SYSTEM_COMPONENTS"]
monitoring_enable_managed_prometheus = true

# Security
enable_shielded_nodes       = true
enable_binary_authorization = false
enable_private_endpoint     = false
enable_private_nodes        = true

# Service mesh - Enable Istio
istio      = true
istio_auth = "AUTH_MUTUAL_TLS"

# Addons
dns_cache         = false
gce_pd_csi_driver = true
config_connector  = false

# Release channel
release_channel = "STABLE"

# Firewall
add_cluster_firewall_rules = true
firewall_priority         = 1000

# Node configuration
initial_node_count       = 1
remove_default_node_pool = true
default_max_pods_per_node = 30

# Deletion protection - disabled for POC
deletion_protection = false