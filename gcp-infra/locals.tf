locals {
  name_prefix             = "${data.terraform_remote_state.vpc.outputs.vpc.service_project_name}-${var.vpc_environment}"
  egress_internet_tag     = "${local.name_prefix}-egress-internet"
  cluster_name            = "${local.name_prefix}-gke-${data.terraform_remote_state.vpc.outputs.region}-01"
  node_pools_all_tags     = concat(var.node_pools_tags["all"], ["${local.egress_internet_tag}"])
  egress_internet_tag_map = tomap({ all = local.node_pools_all_tags })
  node_pools_tags         = merge(var.node_pools_tags, local.egress_internet_tag_map)
}