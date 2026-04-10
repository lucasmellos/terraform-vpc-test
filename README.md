# Realtime Region on GCP (Cloud Foundation Fabric)

This module is a GCP adaptation of SignalWire's DigitalOcean realtime-region stack (`realtime-region-do`) using [Cloud Foundation Fabric](https://github.com/GoogleCloudPlatform/cloud-foundation-fabric/) modules.

## What was translated

- VPC + subnet + GKE pod/service secondary ranges using `net-vpc`
- Firewall rules for RTP/SIP/TURN-style traffic using `net-vpc-firewall`
- GKE Standard cluster and node pools using `gke-cluster-standard` + `gke-nodepool`
- Public DNS zone for region delegation using `dns`
- Kafka option using `managed-kafka`
- Secret storage with `secret-manager`

## DO -> GCP mapping

- DigitalOcean Kubernetes -> GKE Standard
- DigitalOcean VPC -> Google VPC + subnet
- DigitalOcean Firewalls -> VPC firewall rules
- Route53 zone for region DNS -> Cloud DNS managed public zone
- DigitalOcean Redis DB clusters -> Memorystore Redis instances
- AWS Secrets Manager -> Google Secret Manager

## Project: existing or created by this module

- **Existing project (default):** set `create_project = false` (or omit it) and pass `project_id`.
- **New project:** set `create_project = true`, plus `billing_account` and `project_parent` (`folders/...` or `organizations/...`). The Fabric `project` module creates the project, enables the APIs this stack needs, and the effective id is in the `project_id` output. Use `project_id_prefix` (or rely on `environment`) for the generated project id prefix.

Credentials must allow creating projects under the parent when `create_project` is true (for example `roles/resourcemanager.projectCreator` on the folder plus billing linkage).

## Input variables (reference)

Use **only** the variable names below when calling this module. There are no `customer_id`, `hyperscaler`, `installation_uuid`, or `module_version` inputs—if your orchestrator uses those for its own metadata, do not pass them into the module (map them in a root module or drop them).

### Project mode

| Name | Required | Description |
|------|----------|-------------|
| `create_project` | No (default `false`) | If `true`, create a GCP project via Fabric; then set `billing_account` and `project_parent`. |
| `project_id` | Yes when `create_project` is `false` | Existing GCP project id. |
| `billing_account` | Yes when `create_project` is `true` | Billing account id `01XXXX-XXXXXX-XXXXXX`. |
| `project_parent` | Yes when `create_project` is `true` | `folders/FOLDER_ID` or `organizations/ORG_ID`. |
| `project_id_prefix` | No | Prefix for generated project id when creating a project; defaults to `environment`. |

### Naming / labels

| Name | Required | Description |
|------|----------|-------------|
| `environment` | Yes | e.g. `dev`, `prod`. |
| `region` | Yes | e.g. `us-central1`. |
| `project_name` | Yes | Logical name used in resource naming. |
| `project_description` | Yes | Human-readable description. |
| `purpose` | Yes | Label/tag purpose string. |
| `labels` | No | Extra resource labels (`{}` default). |
| `region_no_digit` | No | Override region string without trailing digit for naming. |
| `geo_region` | No | Optional geo bucket (`us`, `eu`, `asia`, …). |
| `region_slug_overrides` | No | Map of `region` → short slug for names. |

### Network & GKE

| Name | Required | Description |
|------|----------|-------------|
| `vpc_name` | Yes | VPC short name. |
| `cidr_block` | Yes | Primary subnet CIDR. |
| `cluster_subnet` | Yes | Secondary range for pods. |
| `service_subnet` | Yes | Secondary range for services. |
| `cluster_name` | Yes | GKE cluster short name. |
| `k8s_version` | No | GKE version (default `1.31`). |
| `maintenance_start_time` | No | Daily maintenance window start `HH:MM` (default `04:00`). |
| `default_node_pool` | No | Object: `machine_type`, `autoscale_nodes` `{ min_nodes, max_nodes }`, optional `taints`. |
| `media_node_pool` | No | `machine_type`, `autoscale_nodes`. |
| `external_rtp_node_pool` | No | Same shape as media. |
| `external_sip_node_pool` | No | Same shape as media. |

### Redis (Memorystore) — all required

Each is an object: `{ db_version = "REDIS_7_2", memory_size_gb = number, node_count = number }`.

| Name |
|------|
| `redis_warehouse_cluster` |
| `redis_hagrid_cluster` |
| `redis_registrar_cluster` |
| `redis_chat_cluster` |
| `redis_cluster_event` |
| `redis_cluster_conference_manager` |
| `redis_queue_manager_cluster` |

### Kafka (optional)

| Name | Required | Description |
|------|----------|-------------|
| `kafka_cluster` | No (default `null`) | Object **only**: `{ vcpu_count = number, memory_bytes = number }`. Omit the whole block to skip Managed Kafka. **Do not** pass `vcpu_count` or `memory_bytes` as top-level module arguments—they are invalid here. |

### Integration / automation pitfalls

- **Typo:** Terraform reported `reate_project` — the module argument is `create_project`.
- **Wrong nesting:** Managed Kafka capacity belongs under `kafka_cluster = { vcpu_count = …, memory_bytes = … }`, not as separate module inputs.
- **Metadata:** Pass-through fields from your platform (`customer_id`, `installation_uuid`, etc.) are not module variables; including them causes “Unsupported argument”.

## Notes

- The original module also creates AWS IAM/bootstrap resources for external-dns and Route53 integration. This GCP adaptation intentionally uses Cloud DNS directly instead.
- If you need equivalent ExternalDNS IAM/workload identity wiring on GCP, add a GSA + Workload Identity binding and configure external-dns for Cloud DNS provider.
- Managed Kafka capacity in GCP is defined by `vcpu_count` and `memory_bytes` (not DO size slugs).

## Usage

### Existing GCP project

```hcl
module "realtime_region_gcp" {
  source = "./realtime-region-gcp-fabric"

  project_id          = "my-project"
  project_name        = "realtime-us"
  project_description = "Realtime region"
  environment         = "prod"
  region              = "us-central1"
  purpose             = "realtime"

  vpc_name       = "core"
  cidr_block     = "10.80.0.0/20"
  cluster_subnet = "10.90.0.0/16"
  service_subnet = "10.91.0.0/20"
  cluster_name   = "realtime"

  redis_warehouse_cluster = { db_version = "REDIS_7_2", memory_size_gb = 8, node_count = 2 }
  redis_hagrid_cluster    = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_registrar_cluster = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_chat_cluster      = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_cluster_event     = { db_version = "REDIS_7_2", memory_size_gb = 8, node_count = 2 }
  redis_cluster_conference_manager = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_queue_manager_cluster      = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }

  kafka_cluster = {
    vcpu_count   = 3
    memory_bytes = 3221225472
  }
}
```

### Create project + stack (all-in-one)

```hcl
module "realtime_region_gcp" {
  source = "./realtime-region-gcp-fabric"

  create_project      = true
  billing_account     = "01XXXX-XXXXXX-XXXXXX"
  project_parent      = "folders/123456789012"
  project_id_prefix   = "rtc" # optional; defaults to environment
  project_name        = "realtime-us"
  project_description = "Realtime region"
  environment         = "prod"
  region              = "us-central1"
  purpose             = "realtime"

  vpc_name       = "core"
  cidr_block     = "10.80.0.0/20"
  cluster_subnet = "10.90.0.0/16"
  service_subnet = "10.91.0.0/20"
  cluster_name   = "realtime"

  redis_warehouse_cluster          = { db_version = "REDIS_7_2", memory_size_gb = 8, node_count = 2 }
  redis_hagrid_cluster             = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_registrar_cluster          = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_chat_cluster               = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_cluster_event              = { db_version = "REDIS_7_2", memory_size_gb = 8, node_count = 2 }
  redis_cluster_conference_manager = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }
  redis_queue_manager_cluster      = { db_version = "REDIS_7_2", memory_size_gb = 4, node_count = 1 }

  kafka_cluster = {
    vcpu_count   = 3
    memory_bytes = 3221225472
  }
}

# After apply: module.realtime_region_gcp.project_id
```
# terraform-vpc-test
