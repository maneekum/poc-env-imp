cluster_suffix    = "-cluster2"
environment      = "poc"
vpc_environment  = "poc"
description      = "POC GKE cluster 2 for traffic switching"

regional_cluster = true
zones           = ["us-central1-b"]
kubernetes_version = "1.29.7-gke.1104000"

cluster_subnet                    = "poc-subnet-us-central1-01"
secondary_range_name_default_pods = "poc-subnet-us-central1-01-pods-cluster2"
secondary_range_name_services     = "poc-subnet-us-central1-01-svcs-cluster2"
master_ipv4_cidr_block           = "10.0.1.0/28"

master_authorized_networks = [
  {
    cidr_block   = "0.0.0.0/0"
    display_name = "POC Access"
  }
]

node_pools = [
  {
    name                        = "poc-nodepool-cluster2"
    auto_repair                 = true
    autoscaling                 = true
    node_locations              = "us-central1-b"
    auto_upgrade                = true
    disk_size_gb                = 50
    disk_type                   = "pd-standard"
    enable_integrity_monitoring = true
    enable_secure_boot          = true
    image_type                  = "COS_CONTAINERD"
    initial_node_count          = "1"
    machine_type                = "e2-standard-2"
    max_count                   = 2
    max_surge                   = 1
    max_unavailable             = 0
    min_count                   = 1
    preemptible                 = true
    node_count                  = 1
    pod_range                   = "poc-subnet-us-central1-01-pods-cluster2"
  }
]

node_pools_labels = {
  all = {}
  poc-nodepool-cluster2 = {
    environment = "poc"
    cluster     = "cluster2"
  }
}

node_pools_tags = {
  all = []
  poc-nodepool-cluster2 = []
}

node_pools_oauth_scopes = {
  all = ["https://www.googleapis.com/auth/cloud-platform"]
  poc-nodepool-cluster2 = ["https://www.googleapis.com/auth/cloud-platform"]
}

enable_vertical_pod_autoscaling = false
horizontal_pod_autoscaling     = true
http_load_balancing           = true
network_policy               = true
network_policy_provider      = "CALICO"
datapath_provider           = "ADVANCED_DATAPATH"

maintenance_start_time = "04:00"
maintenance_end_time   = "08:00"
maintenance_exclusions = []

logging_service               = "logging.googleapis.com/kubernetes"
logging_enabled_components    = ["SYSTEM_COMPONENTS", "WORKLOADS"]
monitoring_service           = "monitoring.googleapis.com/kubernetes"
monitoring_enabled_components = ["SYSTEM_COMPONENTS"]
monitoring_enable_managed_prometheus = true

enable_shielded_nodes       = true
enable_binary_authorization = false
enable_private_endpoint     = false
enable_private_nodes        = true

istio      = true
istio_auth = "AUTH_MUTUAL_TLS"

dns_cache         = false
gce_pd_csi_driver = true
config_connector  = false

release_channel = "STABLE"

add_cluster_firewall_rules = true
firewall_priority         = 1000

initial_node_count       = 1
remove_default_node_pool = true
default_max_pods_per_node = 30

deletion_protection = false