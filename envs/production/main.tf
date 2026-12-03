locals {
  environment       = "production"
  environment_short = "prod"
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

  # Hardened access control: strict ingress + IAP + least-privilege IAM invokers.
  ingress                   = var.ingress
  authorized_invokers       = var.authorized_invokers
  enable_iap                = var.enable_iap
  iap_authorized_principals = var.iap_authorized_principals
  vpc_access                = var.vpc_access

  # Regional secret replication and optional CMEK.
  secret_replication_locations = var.secret_replication_locations
  kms_key_name                 = var.kms_key_name

  # Production scaling, warm instances, explicit limits, and deletion protection.
  min_instance_count               = var.min_instance_count
  max_instance_count               = var.max_instance_count
  max_instance_request_concurrency = 80
  cpu_limit                        = var.cpu_limit
  memory_limit                     = var.memory_limit
  cpu_idle                         = false
  startup_cpu_boost                = true
  deletion_protection              = true

  # Audit logging enabled at both container and GCP Data Access Audit Log layers.
  log_level                         = "INFO"
  enable_audit_logging              = true
  enable_gcp_data_access_audit_logs = var.enable_gcp_data_access_audit_logs

  env_vars = var.env_vars
  labels = merge(
    {
      cost-center = "marketing-platform-prod"
      compliance  = "audit-enabled"
    },
    var.labels,
  )
}
