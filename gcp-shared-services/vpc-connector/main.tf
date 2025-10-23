# Serverless VPC Connector
resource "google_vpc_access_connector" "poc_connector" {
  name          = "poc-vpc-connector"
  project       = var.serverless_project
  region        = var.region
  ip_cidr_range = "10.0.4.0/28"
  network       = data.terraform_remote_state.vpc.outputs.vpc.network_self_link

  min_throughput = 200
  max_throughput = 300

  subnet {
    name       = "poc-serverless-connector-subnet"
    project_id = var.host_project
  }
}

# Storage bucket for Cloud Function source
resource "google_storage_bucket" "function_bucket" {
  name     = "${var.serverless_project}-poc-functions"
  location = "US"
  project  = var.serverless_project
}

resource "google_storage_bucket_object" "function_source" {
  name   = "function-source.zip"
  bucket = google_storage_bucket.function_bucket.name
  source = data.archive_file.function_zip.output_path
}

data "archive_file" "function_zip" {
  type        = "zip"
  output_path = "/tmp/function-source.zip"
  source {
    content = <<EOF
import functions_framework
import requests
import json

@functions_framework.http
def test_connectivity(request):
    results = {}
    
    # Test PSC endpoint connectivity
    try:
        response = requests.get('http://10.0.1.200', timeout=5)
        results['psc_database'] = {
            'status': 'success',
            'status_code': response.status_code,
            'response': response.text[:100]
        }
    except Exception as e:
        results['psc_database'] = {
            'status': 'failed',
            'error': str(e)
        }
    
    # Test cluster connectivity (through internal LB)
    try:
        response = requests.get('http://10.0.1.100', timeout=5)
        results['gke_cluster'] = {
            'status': 'success', 
            'status_code': response.status_code
        }
    except Exception as e:
        results['gke_cluster'] = {
            'status': 'failed',
            'error': str(e)
        }
    
    return json.dumps(results, indent=2)
EOF
    filename = "main.py"
  }
  source {
    content = "functions-framework==3.*\nrequests==2.*"
    filename = "requirements.txt"
  }
}

# Cloud Function to test VPC connectivity
resource "google_cloudfunctions_function" "vpc_test_function" {
  name        = "poc-vpc-test-function"
  project     = var.serverless_project
  region      = var.region
  description = "Test function for VPC connector and PSC connectivity"
  runtime     = "python39"

  available_memory_mb   = 128
  source_archive_bucket = google_storage_bucket.function_bucket.name
  source_archive_object = google_storage_bucket_object.function_source.name
  
  trigger {
    http_trigger {
      url = ""
    }
  }
  
  entry_point = "test_connectivity"

  vpc_connector                 = google_vpc_access_connector.poc_connector.id
  vpc_connector_egress_settings = "PRIVATE_RANGES_ONLY"
}