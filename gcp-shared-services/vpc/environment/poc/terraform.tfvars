environment     = "poc"
host_project    = "poc-host-project"
service_project = "poc-service-project"
region          = "us-central1"

psn_private_ip_address_prefix_length = "20"
psn_private_ip_address_first_ip      = "10.0.16.0"

nat_ip_address_count = "1"
router_asn           = "65001"

subnets = [
  {
    subnet_name               = "poc-subnet-us-central1-01"
    subnet_ip                 = "10.0.1.0/24"
    subnet_region             = "us-central1"
    subnet_private_access     = "true"
    subnet_flow_logs          = "false"
    subnet_flow_logs_interval = "INTERVAL_10_MIN"
    subnet_flow_logs_sampling = 0.7
    subnet_flow_logs_metadata = "INCLUDE_ALL_METADATA"
  },
  {
    subnet_name   = "poc-proxy-subnet-us-central1"
    subnet_ip     = "10.0.2.0/25"
    subnet_region = "us-central1"
    purpose       = "REGIONAL_MANAGED_PROXY"
    role          = "ACTIVE"
  },
  {
    subnet_name   = "poc-psc-subnet-us-central1-01"
    subnet_ip     = "10.0.3.0/28"
    subnet_region = "us-central1"
    purpose       = "PRIVATE_SERVICE_CONNECT"
  },
  {
    subnet_name   = "poc-psc-subnet-us-central1-02"
    subnet_ip     = "10.0.3.16/28"
    subnet_region = "us-central1"
    purpose       = "PRIVATE_SERVICE_CONNECT"
  },
  {
    subnet_name               = "poc-serverless-connector-subnet"
    subnet_ip                 = "10.0.4.0/28"
    subnet_region             = "us-central1"
    subnet_private_access     = "true"
    subnet_flow_logs          = "false"
  }
]

secondary_ranges = {
  poc-subnet-us-central1-01 = [
    {
      range_name    = "poc-subnet-us-central1-01-pods"
      ip_cidr_range = "10.0.8.0/22"
    },
    {
      range_name    = "poc-subnet-us-central1-01-svcs"
      ip_cidr_range = "10.0.12.0/22"
    },
    {
      range_name    = "poc-subnet-us-central1-01-pods-cluster2"
      ip_cidr_range = "10.0.20.0/22"
    },
    {
      range_name    = "poc-subnet-us-central1-01-svcs-cluster2"
      ip_cidr_range = "10.0.24.0/22"
    }
  ]
}

routes = [
  {
    name              = "egress-internet-poc"
    description       = "route through IGW to access internet"
    destination_range = "0.0.0.0/0"
    tags              = "poc-egress-internet"
    next_hop_internet = "true"
  }
]

advertised_ip_ranges = [
  {
    range       = "35.191.0.0/16"
    description = "Healthchecks from load balancer"
  },
  {
    range       = "130.211.0.0/22"
    description = "Healthchecks from load balancer"
  }
]