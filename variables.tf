variable "project_id" {
  description = "Existing GCP project ID."
  type        = string
}

variable "environment" {
  description = "Environment name (e.g. dev, prod)."
  type        = string
}

variable "region" {
  description = "GCP region (e.g. us-central1)."
  type        = string
}

variable "region_slug_overrides" {
  description = "Optional overrides for the short region slug used in resource names (key = var.region, e.g. \"us-central1\" = \"usc1\")."
  type        = map(string)
  default     = {}
}

variable "vpc_name" {
  description = "VPC short name."
  type        = string
}

variable "cidr_block" {
  description = "Primary subnet CIDR for the VPC subnet."
  type        = string
}

variable "cluster_subnet" {
  description = "Secondary CIDR range for pods (GKE-style naming preserved for subnet range keys)."
  type        = string
}

variable "service_subnet" {
  description = "Secondary CIDR range for services."
  type        = string
}
