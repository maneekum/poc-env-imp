data "terraform_remote_state" "vpc" {
  backend = "gcs"
  config = {
    bucket = "poc-terraform-state-bucket"
    prefix = "vpc"
  }
}