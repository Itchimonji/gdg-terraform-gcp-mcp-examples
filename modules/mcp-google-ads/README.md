# `modules/mcp-google-ads`

Reusable, security-hardened Terraform module for deploying the **Google Ads MCP Server** on **Google Cloud Run (v2)** using official Google Terraform Modules.

## What This Module Provisions

1. **Automated API Enablement (`google_project_service`):** Enables `run.googleapis.com`, `secretmanager.googleapis.com`, `iam.googleapis.com`, `logging.googleapis.com`, and (when `enable_iap = true`) `iap.googleapis.com` with `disable_on_destroy = false`.
2. **Least-Privilege Runtime Service Account (`terraform-google-modules/service-accounts/google` `~> 5.1`):** Creates a dedicated non-default service account (`sa-<service_name>-<env_short>`) with `generate_keys = false` and strictly `roles/logging.logWriter` at the project level.
3. **Secret Manager Containers (`GoogleCloudPlatform/secret-manager/google` `~> 0.10`):** Provisions empty Secret Manager containers (`create_version = false`, never storing secret values in Terraform state) for Google Ads credentials and binds `roles/secretmanager.secretAccessor` exclusively to the dedicated runtime SA on those secrets.
4. **Hardened Cloud Run v2 Service (`GoogleCloudPlatform/cloud-run/google//modules/v2` `~> 0.34`):**
   - Runs on Gen2 execution environment with startup & liveness probes.
   - Mounts Secret Manager secrets exclusively via `env_secret_vars`.
   - Enforces IAM-only access (`allUsers` and `allAuthenticatedUsers` are blocked by input validation).
   - Supports native Cloud Run IAP (`enable_iap = true`) with automatic `launch_stage = "BETA"`, IAP service agent authorization, and precondition enforcement requiring at least one authorized IAP principal.
5. **Optional GCP Data Access Audit Logging (`google_project_iam_audit_config`):** Enables `ADMIN_READ`, `DATA_READ`, and `DATA_WRITE` audit logs for `run.googleapis.com` and `secretmanager.googleapis.com`.

## Usage

```hcl
module "mcp_google_ads" {
  source = "../../modules/mcp-google-ads"

  project_id        = "my-gcp-project-prod"
  region            = "europe-west3"
  environment       = "production"
  environment_short = "prod"
  service_name      = "mcp-google-ads"

  container_image = "europe-west3-docker.pkg.dev/my-gcp-project-prod/mcp-servers/google-ads-mcp@sha256:..."

  ingress = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"
  authorized_invokers = [
    "serviceAccount:ai-agent@my-gcp-project-prod.iam.gserviceaccount.com",
  ]

  enable_iap = true
  iap_authorized_principals = [
    "group:google-ads-mcp-operators@example.com",
  ]

  min_instance_count                = 1
  max_instance_count                = 20
  cpu_limit                         = "2"
  memory_limit                      = "1Gi"
  cpu_idle                          = false
  deletion_protection               = true
  enable_audit_logging              = true
  enable_gcp_data_access_audit_logs = true
  secret_replication_locations      = ["europe-west3", "europe-west1"]
}
```

## Requirements

| Name | Version |
| :--- | :--- |
| `terraform` | `>= 1.5.0` |
| `google` | `~> 7.0` |
| `google-beta` | `~> 7.0` |

## Upstream Modules

| Name | Source | Version |
| :--- | :--- | :--- |
| `runtime_service_account` | `terraform-google-modules/service-accounts/google` | `~> 5.1` |
| `secrets` | `GoogleCloudPlatform/secret-manager/google` | `~> 0.10` |
| `cloud_run` | `GoogleCloudPlatform/cloud-run/google//modules/v2` | `~> 0.34` |

## Inputs

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `project_id` | Google Cloud project ID | `string` | n/a | yes |
| `region` | Google Cloud region for Cloud Run v2 | `string` | n/a | yes |
| `environment` | Environment name (`development`, `staging`, `production`) | `string` | n/a | yes |
| `environment_short` | Short environment suffix (`dev`, `stg`, `prod`) | `string` | n/a | yes |
| `container_image` | Container image URI (SHA256 digest recommended for prod) | `string` | n/a | yes |
| `service_name` | Base service name combined with `environment_short` | `string` | `"mcp-google-ads"` | no |
| `service_description` | Description attached to Cloud Run service | `string` | `"Hardened Google Ads MCP Server on Cloud Run (v2)."` | no |
| `container_port` | Listening port exposed by the MCP container | `number` | `8080` | no |
| `health_check_path` | Optional HTTP probe path (uses TCP socket probes when `null`) | `string` | `null` | no |
| `ingress` | Cloud Run v2 ingress mode | `string` | `"INGRESS_TRAFFIC_INTERNAL_ONLY"` | no |
| `authorized_invokers` | IAM principals granted `roles/run.invoker` (no public principals) | `list(string)` | `[]` | no |
| `enable_iap` | Enable native IAP on Cloud Run v2 | `bool` | `false` | no |
| `iap_authorized_principals` | IAM principals granted `roles/iap.httpsResourceAccessor` | `list(string)` | `[]` | no |
| `vpc_access` | Optional Direct VPC Egress or VPC Access Connector config | `object(...)` | `null` | no |
| `google_ads_secrets` | Map of env var names to Secret Manager secret suffixes & versions | `map(object(...))` | Client ID, Client Secret, Developer Token, Refresh Token | no |
| `secret_replication_locations` | Optional list of regions for user-managed secret replication | `list(string)` | `[]` | no |
| `kms_key_name` | Optional Cloud KMS CryptoKey ID for CMEK | `string` | `null` | no |
| `min_instance_count` | Minimum Cloud Run instances | `number` | `0` | no |
| `max_instance_count` | Maximum Cloud Run instances | `number` | `10` | no |
| `max_instance_request_concurrency` | Max concurrent requests per instance | `number` | `80` | no |
| `cpu_limit` | CPU limit per instance | `string` | `"1"` | no |
| `memory_limit` | Memory limit per instance | `string` | `"512Mi"` | no |
| `cpu_idle` | Allocate CPU only during request processing | `bool` | `true` | no |
| `startup_cpu_boost` | Boost CPU during container startup | `bool` | `true` | no |
| `request_timeout` | Max request duration | `string` | `"300s"` | no |
| `deletion_protection` | Prevent accidental deletion of Cloud Run service | `bool` | `true` | no |
| `env_vars` | Additional non-sensitive environment variables (credential keys rejected) | `map(string)` | `{}` | no |
| `log_level` | Structured log level (`DEBUG`, `INFO`, `WARNING`, `ERROR`, `CRITICAL`) | `string` | `"INFO"` | no |
| `enable_audit_logging` | Enable structured JSON audit logging in container | `bool` | `true` | no |
| `enable_gcp_data_access_audit_logs` | Enable GCP project-level Data Access Audit Logs for Cloud Run & Secret Manager | `bool` | `false` | no |
| `enable_apis` | Automatically enable required GCP APIs | `bool` | `true` | no |
| `labels` | Additional resource labels | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| :--- | :--- |
| `service_name` | Name of the deployed Cloud Run v2 service |
| `service_id` | Full resource ID of the Cloud Run v2 service |
| `service_uri` | Primary URI serving traffic for the MCP server |
| `location` | Region where the service is deployed |
| `latest_ready_revision` | Latest ready revision name |
| `runtime_service_account_email` | Email of the dedicated least-privilege runtime SA |
| `runtime_service_account_iam_member` | `serviceAccount:...` IAM member string |
| `secret_names` | Full Secret Manager secret resource names |
| `secret_ids_by_env_var` | Map of container env var names to Secret Manager secret IDs |
| `iap_enabled` | Whether native IAP is enabled on the Cloud Run service |
