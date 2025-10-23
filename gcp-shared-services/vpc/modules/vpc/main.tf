locals {
  network_name = "${var.environment}-vpc"
}

# VPC Network
resource "google_compute_network" "vpc" {
  name                    = local.network_name
  auto_create_subnetworks = false
  project                 = var.host_project
}

# Subnets
resource "google_compute_subnetwork" "subnets" {
  for_each = { for subnet in var.subnets : subnet.subnet_name => subnet }

  name                     = each.value.subnet_name
  ip_cidr_range           = each.value.subnet_ip
  region                  = each.value.subnet_region
  network                 = google_compute_network.vpc.id
  private_ip_google_access = each.value.subnet_private_access == "true"
  project                 = var.host_project
  purpose                 = each.value.purpose
  role                    = each.value.role

  dynamic "secondary_ip_range" {
    for_each = lookup(var.secondary_ranges, each.value.subnet_name, [])
    content {
      range_name    = secondary_ip_range.value.range_name
      ip_cidr_range = secondary_ip_range.value.ip_cidr_range
    }
  }

  dynamic "log_config" {
    for_each = each.value.subnet_flow_logs == "true" ? [1] : []
    content {
      aggregation_interval = each.value.subnet_flow_logs_interval
      flow_sampling        = each.value.subnet_flow_logs_sampling
      metadata             = each.value.subnet_flow_logs_metadata
    }
  }
}

# Cloud Router
resource "google_compute_router" "router" {
  name    = "${var.environment}-router-${var.region}-01"
  region  = var.region
  network = google_compute_network.vpc.id
  project = var.host_project

  bgp {
    asn               = var.router_asn
    advertise_mode    = "CUSTOM"
    advertised_groups = ["ALL_SUBNETS"]

    dynamic "advertised_ip_ranges" {
      for_each = var.advertised_ip_ranges
      content {
        range       = advertised_ip_ranges.value.range
        description = advertised_ip_ranges.value.description
      }
    }
  }
}

# Cloud NAT
resource "google_compute_router_nat" "nat" {
  name                               = "${var.environment}-nat-${var.region}-01"
  router                            = google_compute_router.router.name
  region                            = var.region
  nat_ip_allocate_option            = "MANUAL_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  project                           = var.host_project

  nat_ips = google_compute_address.nat_ips[*].self_link

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# NAT IP addresses
resource "google_compute_address" "nat_ips" {
  count   = var.nat_ip_address_count
  name    = "${var.environment}-nat-ip-${var.region}-${format("%02d", count.index + 1)}"
  region  = var.region
  project = var.host_project
}

# Routes
resource "google_compute_route" "routes" {
  for_each = { for route in var.routes : route.name => route }

  name             = each.value.name
  description      = each.value.description
  dest_range       = each.value.destination_range
  network          = google_compute_network.vpc.name
  next_hop_gateway = each.value.next_hop_internet == "true" ? "default-internet-gateway" : null
  priority         = 1000
  tags             = [each.value.tags]
  project          = var.host_project
}

# Private Service Networking
resource "google_compute_global_address" "private_service_networking" {
  name          = "${var.environment}-psn-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = var.psn_private_ip_address_prefix_length
  address       = var.psn_private_ip_address_first_ip
  network       = google_compute_network.vpc.id
  project       = var.host_project
}

resource "google_service_networking_connection" "private_service_networking" {
  network                 = google_compute_network.vpc.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_service_networking.name]
}

# Firewall rules
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.environment}-allow-internal"
  network = google_compute_network.vpc.name
  project = var.host_project

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.0.0/8"]
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "${var.environment}-allow-ssh"
  network = google_compute_network.vpc.name
  project = var.host_project

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["ssh"]
}

resource "google_compute_firewall" "allow_health_checks" {
  name    = "${var.environment}-allow-health-checks"
  network = google_compute_network.vpc.name
  project = var.host_project

  allow {
    protocol = "tcp"
  }

  source_ranges = ["35.191.0.0/16", "130.211.0.0/22"]
  target_tags   = ["http-server", "https-server"]
}