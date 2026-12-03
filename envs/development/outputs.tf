output "service_name" {
  description = "Name of the development Cloud Run v2 service."
  value       = module.mcp_google_ads.service_name
}

output "service_uri" {
  description = "URI of the development Google Ads MCP Server."
  value       = module.mcp_google_ads.service_uri
}

output "runtime_service_account_email" {
  description = "Email of the dedicated development runtime service account."
  value       = module.mcp_google_ads.runtime_service_account_email
}

output "secret_names" {
  description = "Secret Manager secret resource names provisioned for development."
  value       = module.mcp_google_ads.secret_names
}

output "secret_ids_by_env_var" {
  description = "Map of container env vars to Secret Manager secret IDs for out-of-band population."
  value       = module.mcp_google_ads.secret_ids_by_env_var
}

output "iap_enabled" {
  description = "Whether IAP is enabled on the development Cloud Run service."
  value       = module.mcp_google_ads.iap_enabled
}
