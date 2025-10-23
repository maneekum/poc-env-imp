terraform {
  backend "gcs" {
    bucket = "poc-terraform-state-bucket"  # Replace with your bucket name
    prefix = "vpc"
  }
}