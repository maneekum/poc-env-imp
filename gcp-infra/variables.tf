variable "cluster_suffix" {
  description = "Suffix for cluster name"
  type        = string
  default     = ""
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_environment" {
  description = "VPC environment name"
  type        = string
}

variable "description" {
  description = "Cluster description"
  type        = string
  default     = "GKE cluster"
}

variable "regional_cluster" {
  description = "Whether to create a regional cluster"
  type        = bool
  default     = true
}

variable "zones" {
  description = "List of zones"
  type        = list(string)
  default     = ["us-central1-a"]
}

variable "kubernetes_version" {
  description = "Kubernetes version"
  type        = string
  default     = "latest"
}

variable "cluster_subnet" {
  description = "Cluster subnet name"
  type        = string
}

variable "secondary_range_name_default_pods" {
  description = "Secondary range name for pods"
  type        = string
}

variable "secondary_range_name_services" {
  description = "Secondary range name for services"
  type        = string
}

variable "master_ipv4_cidr_block" {
  description = "Master IPv4 CIDR block"
  type        = string
}

variable "master_authorized_networks" {
  description = "Master authorized networks"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
}

variable "node_pools" {
  description = "Node pools configuration"
  type = list(object({
    name                        = string
    auto_repair                 = bool
    autoscaling                 = bool
    node_locations              = string
    auto_upgrade                = bool
    disk_size_gb                = number
    disk_type                   = string
    enable_integrity_monitoring = bool
    enable_secure_boot          = bool
    image_type                  = string
    initial_node_count          = string
    machine_type                = string
    max_count                   = number
    max_surge                   = number
    max_unavailable             = number
    min_count                   = number
    preemptible                 = bool
    node_count                  = number
    pod_range                   = string
  }))
  default = []
}

variable "node_pools_labels" {
  description = "Node pools labels"
  type        = map(map(string))
  default     = {}
}

variable "node_pools_tags" {
  description = "Node pools tags"
  type        = map(list(string))
  default     = {}
}

variable "node_pools_oauth_scopes" {
  description = "Node pools OAuth scopes"
  type        = map(list(string))
  default     = {}
}

variable "enable_vertical_pod_autoscaling" {
  description = "Enable vertical pod autoscaling"
  type        = bool
  default     = false
}

variable "horizontal_pod_autoscaling" {
  description = "Enable horizontal pod autoscaling"
  type        = bool
  default     = true
}

variable "http_load_balancing" {
  description = "Enable HTTP load balancing"
  type        = bool
  default     = true
}

variable "network_policy" {
  description = "Enable network policy"
  type        = bool
  default     = true
}

variable "network_policy_provider" {
  description = "Network policy provider"
  type        = string
  default     = "CALICO"
}

variable "datapath_provider" {
  description = "Datapath provider"
  type        = string
  default     = "ADVANCED_DATAPATH"
}

variable "maintenance_start_time" {
  description = "Maintenance start time"
  type        = string
  default     = "03:00"
}

variable "maintenance_end_time" {
  description = "Maintenance end time"
  type        = string
  default     = "07:00"
}

variable "maintenance_exclusions" {
  description = "Maintenance exclusions"
  type = list(object({
    name            = string
    start_time      = string
    end_time        = string
    exclusion_scope = string
  }))
  default = []
}

variable "logging_service" {
  description = "Logging service"
  type        = string
  default     = "logging.googleapis.com/kubernetes"
}

variable "logging_enabled_components" {
  description = "Logging enabled components"
  type        = list(string)
  default     = ["SYSTEM_COMPONENTS", "WORKLOADS"]
}

variable "monitoring_service" {
  description = "Monitoring service"
  type        = string
  default     = "monitoring.googleapis.com/kubernetes"
}

variable "monitoring_enabled_components" {
  description = "Monitoring enabled components"
  type        = list(string)
  default     = ["SYSTEM_COMPONENTS"]
}

variable "monitoring_enable_managed_prometheus" {
  description = "Enable managed Prometheus"
  type        = bool
  default     = false
}

variable "enable_shielded_nodes" {
  description = "Enable shielded nodes"
  type        = bool
  default     = true
}

variable "enable_binary_authorization" {
  description = "Enable binary authorization"
  type        = bool
  default     = false
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint"
  type        = bool
  default     = false
}

variable "enable_private_nodes" {
  description = "Enable private nodes"
  type        = bool
  default     = true
}

variable "istio" {
  description = "Enable Istio"
  type        = bool
  default     = false
}

variable "istio_auth" {
  description = "Istio auth mode"
  type        = string
  default     = "AUTH_MUTUAL_TLS"
}

variable "dns_cache" {
  description = "Enable DNS cache"
  type        = bool
  default     = false
}

variable "gce_pd_csi_driver" {
  description = "Enable GCE PD CSI driver"
  type        = bool
  default     = true
}

variable "config_connector" {
  description = "Enable Config Connector"
  type        = bool
  default     = false
}

variable "release_channel" {
  description = "Release channel"
  type        = string
  default     = "STABLE"
}

variable "add_cluster_firewall_rules" {
  description = "Add cluster firewall rules"
  type        = bool
  default     = true
}

variable "firewall_priority" {
  description = "Firewall priority"
  type        = number
  default     = 1000
}

variable "initial_node_count" {
  description = "Initial node count"
  type        = number
  default     = 1
}

variable "remove_default_node_pool" {
  description = "Remove default node pool"
  type        = bool
  default     = true
}

variable "default_max_pods_per_node" {
  description = "Default max pods per node"
  type        = number
  default     = 30
}

variable "deletion_protection" {
  description = "Enable deletion protection"
  type        = bool
  default     = false
}