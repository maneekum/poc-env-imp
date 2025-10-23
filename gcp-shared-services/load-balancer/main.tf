# Global IP for external load balancer
resource "google_compute_global_address" "poc_external_ip" {
  name    = "poc-external-lb-ip"
  project = var.host_project
}

# Health check
resource "google_compute_health_check" "poc_health_check" {
  name    = "poc-health-check"
  project = var.host_project

  http_health_check {
    port         = 80
    request_path = "/healthz"
  }

  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3
}

# Network Endpoint Groups (NEGs) for each cluster
resource "google_compute_network_endpoint_group" "cluster1_neg" {
  name         = "poc-cluster1-neg"
  project      = var.service_project
  network      = data.terraform_remote_state.vpc.outputs.vpc.network_name
  subnetwork   = "poc-subnet-us-central1-01"
  default_port = "80"
  zone         = "us-central1-a"
}

resource "google_compute_network_endpoint_group" "cluster2_neg" {
  name         = "poc-cluster2-neg"
  project      = var.service_project
  network      = data.terraform_remote_state.vpc.outputs.vpc.network_name
  subnetwork   = "poc-subnet-us-central1-01"
  default_port = "80"
  zone         = "us-central1-b"
}

# Backend service for cluster 1
resource "google_compute_backend_service" "cluster1_backend" {
  name        = "poc-cluster1-backend"
  project     = var.host_project
  protocol    = "HTTP"
  port_name   = "http"
  timeout_sec = 30

  health_checks = [google_compute_health_check.poc_health_check.id]

  backend {
    group           = google_compute_network_endpoint_group.cluster1_neg.id
    balancing_mode  = "RATE"
    max_rate        = 100
  }

  log_config {
    enable      = true
    sample_rate = 0.1
  }
}

# Backend service for cluster 2
resource "google_compute_backend_service" "cluster2_backend" {
  name        = "poc-cluster2-backend"
  project     = var.host_project
  protocol    = "HTTP"
  port_name   = "http"
  timeout_sec = 30

  health_checks = [google_compute_health_check.poc_health_check.id]

  backend {
    group           = google_compute_network_endpoint_group.cluster2_neg.id
    balancing_mode  = "RATE"
    max_rate        = 100
  }

  log_config {
    enable      = true
    sample_rate = 0.1
  }
}

# URL map with traffic splitting capability
resource "google_compute_url_map" "poc_url_map" {
  name            = "poc-url-map"
  project         = var.host_project
  default_service = google_compute_backend_service.cluster1_backend.id

  host_rule {
    hosts        = ["poc-app.example.com"]
    path_matcher = "poc-path-matcher"
  }

  path_matcher {
    name            = "poc-path-matcher"
    default_service = google_compute_backend_service.cluster1_backend.id

    # Traffic splitting rules
    route_rules {
      priority = 1
      match_rules {
        prefix_match = "/"
        header_matches {
          name  = "canary"
          exact_match = "true"
        }
      }
      route_action {
        weighted_backend_services {
          backend_service = google_compute_backend_service.cluster2_backend.id
          weight         = 100
        }
      }
    }

    route_rules {
      priority = 2
      match_rules {
        prefix_match = "/"
      }
      route_action {
        weighted_backend_services {
          backend_service = google_compute_backend_service.cluster1_backend.id
          weight         = 90
        }
        weighted_backend_services {
          backend_service = google_compute_backend_service.cluster2_backend.id
          weight         = 10
        }
      }
    }
  }
}

# SSL certificate (managed)
resource "google_compute_managed_ssl_certificate" "poc_ssl_cert" {
  name    = "poc-ssl-cert"
  project = var.host_project

  managed {
    domains = ["poc-app.example.com"]
  }
}

# HTTPS proxy
resource "google_compute_target_https_proxy" "poc_https_proxy" {
  name             = "poc-https-proxy"
  project          = var.host_project
  url_map          = google_compute_url_map.poc_url_map.id
  ssl_certificates = [google_compute_managed_ssl_certificate.poc_ssl_cert.id]
}

# HTTP proxy (for redirect)
resource "google_compute_target_http_proxy" "poc_http_proxy" {
  name    = "poc-http-proxy"
  project = var.host_project
  url_map = google_compute_url_map.poc_redirect_url_map.id
}

# URL map for HTTP to HTTPS redirect
resource "google_compute_url_map" "poc_redirect_url_map" {
  name    = "poc-redirect-url-map"
  project = var.host_project

  default_url_redirect {
    https_redirect         = true
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"
    strip_query            = false
  }
}

# Global forwarding rule for HTTPS
resource "google_compute_global_forwarding_rule" "poc_https_forwarding_rule" {
  name       = "poc-https-forwarding-rule"
  project    = var.host_project
  target     = google_compute_target_https_proxy.poc_https_proxy.id
  port_range = "443"
  ip_address = google_compute_global_address.poc_external_ip.address
}

# Global forwarding rule for HTTP
resource "google_compute_global_forwarding_rule" "poc_http_forwarding_rule" {
  name       = "poc-http-forwarding-rule"
  project    = var.host_project
  target     = google_compute_target_http_proxy.poc_http_proxy.id
  port_range = "80"
  ip_address = google_compute_global_address.poc_external_ip.address
}