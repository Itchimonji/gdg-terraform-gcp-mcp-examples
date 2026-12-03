locals {
  clean_service_name = replace(lower(var.service_name), "_", "-")
  clean_environment  = replace(lower(var.environment), "_", "-")
  clean_env_short    = replace(lower(var.environment_short), "_", "-")

  full_service_name = "${local.clean_service_name}-${local.clean_env_short}"

  # GCP service account IDs must be 6-30 characters, lowercase letters/digits/hyphens only.
  service_account_name = trim(substr("sa-${local.full_service_name}", 0, 30), "-")

  common_labels = merge(
    {
      environment = local.clean_environment
      managed-by  = "terraform"
      service     = local.clean_service_name
      workload    = "mcp-server"
    },
    var.labels,
  )

  required_apis = var.enable_apis ? toset(concat(
    [
      "run.googleapis.com",
      "secretmanager.googleapis.com",
      "iam.googleapis.com",
      "logging.googleapis.com",
    ],
    var.enable_iap ? ["iap.googleapis.com"] : [],
  )) : toset([])

  # Normalize secret names (sanitized per GCP naming rules) and retain env var mappings.
  secrets_config = {
    for env_var, cfg in var.google_ads_secrets : env_var => {
      secret_name = "${local.full_service_name}-${replace(lower(cfg.secret_suffix), "_", "-")}"
      version     = cfg.version
    }
  }

  # Secret Manager replication: automatic by default, or user-managed across explicit regions.
  secret_automatic_replication = length(var.secret_replication_locations) == 0 && var.kms_key_name != null ? {
    for _, cfg in local.secrets_config : cfg.secret_name => {
      kms_key_name = var.kms_key_name
    }
  } : {}

  secret_user_managed_replication = length(var.secret_replication_locations) > 0 ? {
    for _, cfg in local.secrets_config : cfg.secret_name => [
      for loc in var.secret_replication_locations : {
        location     = loc
        kms_key_name = var.kms_key_name
      }
    ]
  } : {}

  # When IAP is enabled, prefer explicit iap_authorized_principals and fall back to authorized_invokers.
  effective_iap_members = var.enable_iap ? (
    length(var.iap_authorized_principals) > 0 ? var.iap_authorized_principals : var.authorized_invokers
  ) : []

  default_env_vars = {
    ENVIRONMENT           = local.clean_environment
    LOG_FORMAT            = "json"
    LOG_LEVEL             = upper(var.log_level)
    AUDIT_LOGGING_ENABLED = tostring(var.enable_audit_logging)
  }

  probe_config = {
    initial_delay_seconds = 10
    timeout_seconds       = 5
    period_seconds        = 30
    failure_threshold     = 3
    http_get = var.health_check_path != null ? {
      path = var.health_check_path
      port = tostring(var.container_port)
    } : null
    tcp_socket = var.health_check_path == null ? {
      port = var.container_port
    } : null
  }
}

# ------------------------------------------------------------------------------
# Guardrails (Cross-Variable Preconditions)
# ------------------------------------------------------------------------------

resource "terraform_data" "security_guardrails" {
  lifecycle {
    precondition {
      condition     = var.max_instance_count >= var.min_instance_count
      error_message = "max_instance_count must be greater than or equal to min_instance_count."
    }

    precondition {
      condition     = !var.enable_iap || length(local.effective_iap_members) > 0
      error_message = "When enable_iap is true, at least one principal must be provided in iap_authorized_principals or authorized_invokers so Cloud Run IAP is actively enforced."
    }
  }
}

# ------------------------------------------------------------------------------
# Automated API Enablement
# ------------------------------------------------------------------------------

resource "google_project_service" "required_apis" {
  for_each = local.required_apis

  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}

# ------------------------------------------------------------------------------
# Least-Privilege Runtime Service Account
# ------------------------------------------------------------------------------

module "runtime_service_account" {
  source  = "terraform-google-modules/service-accounts/google"
  version = "~> 5.1"

  project_id         = var.project_id
  names              = [local.service_account_name]
  display_name       = "Google Ads MCP Server Runtime SA (${var.environment})"
  description        = "Dedicated least-privilege runtime service account for ${local.full_service_name} on Cloud Run."
  generate_keys      = false
  grant_xpn_roles    = false
  grant_billing_role = false

  # Strictly grant structured logging write access at the project level;
  # secret access is scoped exclusively per secret in module.secrets below.
  project_roles = [
    "${var.project_id}=>roles/logging.logWriter",
  ]

  depends_on = [google_project_service.required_apis]
}

# ------------------------------------------------------------------------------
# Secret Manager (Secret Containers Only - No Values in Terraform State)
# ------------------------------------------------------------------------------

module "secrets" {
  source  = "GoogleCloudPlatform/secret-manager/google"
  version = "~> 0.10"

  project_id = var.project_id

  # create_version = false provisions empty secret containers only;
  # populate secret versions out-of-band so credentials never enter Terraform state.
  secrets = [
    for _, cfg in local.secrets_config : {
      name           = cfg.secret_name
      create_version = false
    }
  ]

  # Strictly scope roles/secretmanager.secretAccessor to these Google Ads secrets only.
  secret_accessors_list = [
    module.runtime_service_account.iam_email,
  ]

  automatic_replication    = local.secret_automatic_replication
  user_managed_replication = local.secret_user_managed_replication
  add_kms_permissions      = var.kms_key_name != null ? [var.kms_key_name] : []

  labels = {
    for _, cfg in local.secrets_config : cfg.secret_name => local.common_labels
  }

  depends_on = [
    google_project_service.required_apis,
    module.runtime_service_account,
  ]
}

# ------------------------------------------------------------------------------
# Cloud Run v2 Service (Hardened MCP Server)
# ------------------------------------------------------------------------------

module "cloud_run" {
  source  = "GoogleCloudPlatform/cloud-run/google//modules/v2"
  version = "~> 0.34"

  project_id   = var.project_id
  location     = var.region
  service_name = local.full_service_name
  description  = var.service_description

  # Passing service_account while keeping create_service_account = true prevents
  # the upstream module from both creating a duplicate SA and querying the default
  # Compute Engine service account.
  create_service_account = true
  service_account        = module.runtime_service_account.email

  ingress                       = var.ingress
  launch_stage                  = var.enable_iap ? "BETA" : "GA"
  cloud_run_deletion_protection = var.deletion_protection
  execution_environment         = "EXECUTION_ENVIRONMENT_GEN2"
  encryption_key                = var.kms_key_name
  timeout                       = var.request_timeout
  vpc_access                    = var.vpc_access

  max_instance_request_concurrency = tostring(var.max_instance_request_concurrency)

  # Direct IAM invoker access (allUsers / allAuthenticatedUsers blocked by variable validation).
  members = var.authorized_invokers

  # Native Cloud Run IAP bindings (automatically enables iap_enabled, provisions IAP P4SA,
  # and grants roles/iap.httpsResourceAccessor to effective_iap_members when non-empty).
  iap_members = local.effective_iap_members

  service_labels  = local.common_labels
  template_labels = local.common_labels

  template_scaling = {
    min_instance_count = var.min_instance_count
    max_instance_count = var.max_instance_count
  }

  containers = [
    {
      container_name  = local.clean_service_name
      container_image = var.container_image

      ports = {
        name           = "http1"
        container_port = var.container_port
      }

      env_vars = merge(local.default_env_vars, var.env_vars)

      env_secret_vars = {
        for env_var, cfg in local.secrets_config : env_var => {
          secret  = cfg.secret_name
          version = cfg.version
        }
      }

      resources = {
        limits = {
          cpu    = var.cpu_limit
          memory = var.memory_limit
        }
        cpu_idle          = var.cpu_idle
        startup_cpu_boost = var.startup_cpu_boost
      }

      startup_probe  = local.probe_config
      liveness_probe = local.probe_config
    }
  ]

  depends_on = [
    terraform_data.security_guardrails,
    google_project_service.required_apis,
    module.secrets,
  ]
}

# ------------------------------------------------------------------------------
# Optional GCP Data Access Audit Logging (Production Hardening)
# ------------------------------------------------------------------------------

resource "google_project_iam_audit_config" "mcp_data_access_audit" {
  for_each = var.enable_gcp_data_access_audit_logs ? toset([
    "run.googleapis.com",
    "secretmanager.googleapis.com",
  ]) : toset([])

  project = var.project_id
  service = each.key

  audit_log_config {
    log_type = "ADMIN_READ"
  }

  audit_log_config {
    log_type = "DATA_READ"
  }

  audit_log_config {
    log_type = "DATA_WRITE"
  }

  depends_on = [google_project_service.required_apis]
}
