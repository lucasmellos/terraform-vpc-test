terraform {
  required_version = ">= 1.12.2"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 7.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 7.0"
    }
  }
}

provider "google" {
  region = var.region
}

provider "google-beta" {
  region = var.region
}

locals {
  # Short slug per GCP region for naming (e.g. us-central1 -> usc1, us-east1 -> use1). Override or extend via var.region_slug_overrides.
  region_slug_defaults = {
    "us-central1"             = "usc1"
    "us-east1"                = "use1"
    "us-east4"                = "use4"
    "us-east5"                = "use5"
    "us-west1"                = "usw1"
    "us-west2"                = "usw2"
    "us-west3"                = "usw3"
    "us-west4"                = "usw4"
    "us-south1"               = "uss1"
    "northamerica-northeast1" = "nane1"
    "northamerica-northeast2" = "nane2"
    "southamerica-east1"      = "sae1"
    "southamerica-west1"      = "saw1"
    "europe-west1"            = "euw1"
    "europe-west2"            = "euw2"
    "europe-west3"            = "euw3"
    "europe-west4"            = "euw4"
    "europe-west6"            = "euw6"
    "europe-west8"            = "euw8"
    "europe-west9"            = "euw9"
    "europe-west12"           = "euw12"
    "europe-north1"           = "eun1"
    "europe-central2"         = "euc2"
    "europe-southwest1"       = "eusw1"
    "europe-southwest2"       = "eusw2"
    "asia-east1"              = "ase1"
    "asia-east2"              = "ase2"
    "asia-northeast1"         = "asn1"
    "asia-northeast2"         = "asn2"
    "asia-northeast3"         = "asn3"
    "asia-south1"             = "ass1"
    "asia-south2"             = "ass2"
    "asia-southeast1"         = "asse1"
    "asia-southeast2"         = "asse2"
    "australia-southeast1"    = "ause1"
    "australia-southeast2"    = "ause2"
    "me-west1"                = "mew1"
    "me-central1"             = "mec1"
    "me-central2"             = "mec2"
  }
  region_slug_map = merge(local.region_slug_defaults, var.region_slug_overrides)
  region_slug = try(
    local.region_slug_map[var.region],
    substr(replace(lower(var.region), "-", ""), 0, 12)
  )

  name_prefix = local.region_slug
}

module "vpc" {
  source     = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/net-vpc"
  project_id = var.project_id
  name       = lower("vpc-${var.environment}-${var.vpc_name}-${local.name_prefix}-1")
  subnets = [
    {
      name          = lower("sn-${var.environment}-${var.vpc_name}-${local.name_prefix}-1")
      region        = var.region
      ip_cidr_range = var.cidr_block
      secondary_ip_ranges = {
        pods     = { ip_cidr_range = var.cluster_subnet }
        services = { ip_cidr_range = var.service_subnet }
      }
    }
  ]
}
