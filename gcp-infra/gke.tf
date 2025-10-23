module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/beta-private-cluster"
  version = "33.0.3"

  project_id         = data.terraform_remote_state.vpc.outputs.vpc.service_project_name
  name              = "${local.cluster_name}${var.cluster_suffix}"
  description       = var.description
  regional          = var.regional_cluster
  region            = data.terraform_remote_state.vpc.outputs.region
  zones             = var.zones
  network           = data.terraform_remote_state.vpc.outputs.vpc.network_name
  network_project_id = data.terraform_remote_state.vpc.outputs.vpc.host_project_name
  subnetwork        = var.cluster_subnet
  kubernetes_version = var.kubernetes_version

  # Networking
  master_authorized_networks = var.master_authorized_networks
  ip_range_pods             = var.secondary_range_name_default_pods
  ip_range_services         = var.secondary_range_name_services
  master_ipv4_cidr_block    = var.master_ipv4_cidr_block
  enable_private_endpoint   = var.enable_private_endpoint
  enable_private_nodes      = var.enable_private_nodes

  # Node configuration
  initial_node_count       = var.initial_node_count
  remove_default_node_pool = var.remove_default_node_pool
  node_pools              = var.node_pools
  node_pools_labels       = var.node_pools_labels
  node_pools_tags         = local.node_pools_tags
  node_pools_oauth_scopes = var.node_pools_oauth_scopes

  # Features
  enable_vertical_pod_autoscaling = var.enable_vertical_pod_autoscaling
  horizontal_pod_autoscaling     = var.horizontal_pod_autoscaling
  http_load_balancing           = var.http_load_balancing
  network_policy               = var.network_policy
  network_policy_provider      = var.network_policy_provider
  datapath_provider           = var.datapath_provider

  # Maintenance
  maintenance_start_time = var.maintenance_start_time
  maintenance_end_time   = var.maintenance_end_time
  maintenance_exclusions = var.maintenance_exclusions

  # Monitoring and logging
  logging_service               = var.logging_service
  logging_enabled_components    = var.logging_enabled_components
  monitoring_service           = var.monitoring_service
  monitoring_enabled_components = var.monitoring_enabled_components
  monitoring_enable_managed_prometheus = var.monitoring_enable_managed_prometheus

  # Security
  enable_shielded_nodes       = var.enable_shielded_nodes
  enable_binary_authorization = var.enable_binary_authorization
  cluster_resource_labels     = { "mesh_id" : "proj-${data.terraform_remote_state.vpc.outputs.vpc.service_project_name}" }

  # Service mesh
  istio      = var.istio
  istio_auth = var.istio_auth

  # Addons
  dns_cache         = var.dns_cache
  gce_pd_csi_driver = var.gce_pd_csi_driver
  config_connector  = var.config_connector

  # Release channel
  release_channel = var.release_channel

  # Firewall
  add_cluster_firewall_rules = var.add_cluster_firewall_rules
  firewall_priority         = var.firewall_priority

  # Deletion protection
  deletion_protection = var.deletion_protection
}