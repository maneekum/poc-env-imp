variable "host_project" {
  description = "Host project ID"
  type        = string
}

variable "serverless_project" {
  description = "Serverless project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Environment name"
  type        = string
}