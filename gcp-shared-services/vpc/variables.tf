variable "environment" {
  description = "Environment name"
  type        = string
}

variable "host_project" {
  description = "Host project ID"
  type        = string
}

variable "service_project" {
  description = "Service project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "subnets" {
  description = "List of subnets"
  type = list(object({
    subnet_name               = string
    subnet_ip                 = string
    subnet_region             = string
    subnet_private_access     = optional(string, "true")
    subnet_flow_logs          = optional(string, "false")
    subnet_flow_logs_interval = optional(string, "INTERVAL_10_MIN")
    subnet_flow_logs_sampling = optional(number, 0.7)
    subnet_flow_logs_metadata = optional(string, "INCLUDE_ALL_METADATA")
    purpose                   = optional(string)
    role                      = optional(string)
  }))
}

variable "secondary_ranges" {
  description = "Secondary ranges for subnets"
  type = map(list(object({
    range_name    = string
    ip_cidr_range = string
  })))
  default = {}
}

variable "routes" {
  description = "List of routes"
  type = list(object({
    name              = string
    description       = string
    destination_range = string
    tags              = string
    next_hop_internet = string
  }))
  default = []
}

variable "nat_ip_address_count" {
  description = "Number of NAT IP addresses"
  type        = string
  default     = "1"
}

variable "router_asn" {
  description = "Router ASN"
  type        = string
  default     = "65001"
}

variable "psn_private_ip_address_prefix_length" {
  description = "PSN private IP address prefix length"
  type        = string
  default     = "20"
}

variable "psn_private_ip_address_first_ip" {
  description = "PSN private IP address first IP"
  type        = string
  default     = "10.0.0.0"
}

variable "advertised_ip_ranges" {
  description = "Advertised IP ranges"
  type = list(object({
    range       = string
    description = string
  }))
  default = []
}