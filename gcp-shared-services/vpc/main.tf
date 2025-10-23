module "vpc" {
  source = "./modules/vpc"

  environment     = var.environment
  host_project    = var.host_project
  service_project = var.service_project
  region          = var.region

  subnets          = var.subnets
  secondary_ranges = var.secondary_ranges
  routes           = var.routes

  nat_ip_address_count = var.nat_ip_address_count
  router_asn           = var.router_asn

  psn_private_ip_address_prefix_length = var.psn_private_ip_address_prefix_length
  psn_private_ip_address_first_ip      = var.psn_private_ip_address_first_ip

  advertised_ip_ranges = var.advertised_ip_ranges
}