# Mock database instance for PSC demo
resource "google_compute_instance" "mock_database" {
  name         = "poc-mock-database"
  machine_type = "e2-micro"
  zone         = "us-central1-a"
  project      = var.project_id

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-11"
      size  = 10
    }
  }

  network_interface {
    network    = data.terraform_remote_state.vpc.outputs.vpc.network_name
    subnetwork = "poc-subnet-us-central1-01"
    network_ip = "10.0.1.100"
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    apt-get update
    apt-get install -y nginx
    echo "Mock Database Service" > /var/www/html/index.html
    systemctl start nginx
    systemctl enable nginx
  EOF

  tags = ["mock-database"]
}

# Health check for PSC
resource "google_compute_health_check" "psc_health_check" {
  name    = "poc-psc-health-check"
  project = var.project_id

  http_health_check {
    port         = 80
    request_path = "/"
  }

  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3
}

# Backend service for PSC
resource "google_compute_region_backend_service" "psc_backend" {
  name                  = "poc-psc-backend"
  region                = var.region
  project               = var.project_id
  protocol              = "HTTP"
  load_balancing_scheme = "INTERNAL_MANAGED"

  backend {
    group = google_compute_instance_group.mock_db_group.id
  }

  health_checks = [google_compute_health_check.psc_health_check.id]
}

# Instance group for mock database
resource "google_compute_instance_group" "mock_db_group" {
  name      = "poc-mock-db-group"
  zone      = "us-central1-a"
  project   = var.project_id
  instances = [google_compute_instance.mock_database.id]

  named_port {
    name = "http"
    port = "80"
  }
}

# Internal load balancer for PSC
resource "google_compute_forwarding_rule" "psc_forwarding_rule" {
  name                  = "poc-psc-forwarding-rule"
  region                = var.region
  project               = var.project_id
  load_balancing_scheme = "INTERNAL_MANAGED"
  backend_service       = google_compute_region_backend_service.psc_backend.id
  network               = data.terraform_remote_state.vpc.outputs.vpc.network_name
  subnetwork            = "poc-subnet-us-central1-01"
  ip_address            = "10.0.1.200"
  ports                 = ["80"]
}

# PSC Service Attachment
resource "google_compute_service_attachment" "psc_service_attachment" {
  name        = "poc-psc-service-attachment"
  region      = var.region
  project     = var.project_id
  description = "POC PSC service attachment for learning"

  enable_proxy_protocol = false
  connection_preference = "ACCEPT_AUTOMATIC"
  nat_subnets          = ["projects/${var.host_project}/regions/${var.region}/subnetworks/poc-psc-subnet-us-central1-01"]
  target_service       = google_compute_forwarding_rule.psc_forwarding_rule.id

  consumer_accept_lists {
    project_id_or_num = var.project_id
    connection_limit  = 10
  }
}

# PSC Endpoint (consumer side)
resource "google_compute_address" "psc_endpoint_ip" {
  name         = "poc-psc-endpoint-ip"
  region       = var.region
  project      = var.project_id
  subnetwork   = "poc-psc-subnet-us-central1-02"
  address_type = "INTERNAL"
  purpose      = "PRIVATE_SERVICE_CONNECT"
}

resource "google_compute_forwarding_rule" "psc_endpoint" {
  name                  = "poc-psc-endpoint"
  region                = var.region
  project               = var.project_id
  load_balancing_scheme = ""
  target                = google_compute_service_attachment.psc_service_attachment.id
  network               = data.terraform_remote_state.vpc.outputs.vpc.network_name
  ip_address            = google_compute_address.psc_endpoint_ip.id
}