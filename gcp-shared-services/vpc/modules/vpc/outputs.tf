output "vpc" {
  description = "VPC details"
  value = {
    network_name         = google_compute_network.vpc.name
    network_self_link    = google_compute_network.vpc.self_link
    host_project_name    = var.host_project
    service_project_name = var.service_project
    subnets_names        = [for subnet in google_compute_subnetwork.subnets : subnet.name]
    subnets_self_links   = [for subnet in google_compute_subnetwork.subnets : subnet.self_link]
  }
}

output "region" {
  description = "Region"
  value       = var.region
}