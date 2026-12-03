output "service_name" {
  description = "Name of the deployed Cloud Run v2 service."
  value       = module.cloud_run.service_name
}

output "service_id" {
  description = "Full resource ID of the deployed Cloud Run v2 service."
  value       = module.cloud_run.service_id
}

output "service_uri" {
  description = "Primary URI serving traffic for the Google Ads MCP Server."
  value       = module.cloud_run.service_uri
}

output "location" {
  description = "Google Cloud region where the Cloud Run v2 service is deployed."
  value       = module.cloud_run.location
}

output "latest_ready_revision" {
  description = "Latest ready revision name for the Cloud Run v2 service."
  value       = module.cloud_run.latest_ready_revision
}

output "runtime_service_account_email" {
  description = "Email address of the dedicated least-privilege runtime service account."
  value       = module.runtime_service_account.email
}

output "runtime_service_account_iam_member" {
  description = "IAM member string (serviceAccount:...) of the dedicated runtime service account."
  value       = module.runtime_service_account.iam_email
}

output "secret_names" {
  description = "List of Secret Manager secret resource names provisioned for the Google Ads MCP Server."
  value       = module.secrets.secret_names
}

output "secret_ids_by_env_var" {
  description = "Mapping of container environment variable names to their Secret Manager secret IDs."
  value       = { for env_var, cfg in local.secrets_config : env_var => cfg.secret_name }
}

output "iap_enabled" {
  description = "Whether native Identity-Aware Proxy (IAP) is enabled on the Cloud Run v2 service."
  value       = var.enable_iap
}
