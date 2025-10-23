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

variable "environment" {
  description = "Environment name"
  type        = string
}