locals {
  environment       = "development"
  environment_short = "dev"
  service_name      = "mcp-google-ads"
}

module "mcp_google_ads" {
  source = "../../modules/mcp-google-ads"

  project_id        = var.project_id
  region            = var.region
  environment       = local.environment
  environment_short = local.environment_short
  service_name      = local.service_name

  container_image   = var.container_image
  health_check_path = var.health_check_path

  # Access control: strictly IAM-authenticated (no allUsers / allAuthenticatedUsers).
  ingress                   = var.ingress
  authorized_invokers       = var.authorized_invokers
  enable_iap                = var.enable_iap
  iap_authorized_principals = var.iap_authorized_principals

  # Cost-optimized development scaling and moderate resource limits.
  min_instance_count               = var.min_instance_count
  max_instance_count               = var.max_instance_count
  max_instance_request_concurrency = 40
  cpu_limit                        = var.cpu_limit
  memory_limit                     = var.memory_limit
  cpu_idle                         = true
  startup_cpu_boost                = true
  deletion_protection              = false

  # Observability.
  log_level                         = "DEBUG"
  enable_audit_logging              = true
  enable_gcp_data_access_audit_logs = false

  env_vars = var.env_vars
  labels = merge(
    {
      cost-center = "engineering-dev"
    },
    var.labels,
  )
}
