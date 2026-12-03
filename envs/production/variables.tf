variable "project_id" {
  description = "Google Cloud project ID for the production environment."
  type        = string
}

variable "region" {
  description = "Google Cloud region for the production Cloud Run service."
  type        = string
  default     = "europe-west3"
}

variable "container_image" {
  description = "Immutable container image URI for the production Google Ads MCP Server (pin by SHA256 digest, e.g., ...@sha256:...)."
  type        = string
}

variable "ingress" {
  description = "Hardened ingress setting for production. Only internal or internal + Cloud Load Balancing (for IAP) is permitted."
  type        = string
  default     = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"

  validation {
    condition = contains([
      "INGRESS_TRAFFIC_INTERNAL_ONLY",
      "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER",
    ], var.ingress)
    error_message = "Production ingress must be strictly INGRESS_TRAFFIC_INTERNAL_ONLY or INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER."
  }
}

variable "authorized_invokers" {
  description = "IAM principals (groups or agent service accounts) granted roles/run.invoker in production."
  type        = list(string)
  default     = []
}

variable "enable_iap" {
  description = "Enable native Identity-Aware Proxy (IAP) on the production Cloud Run service."
  type        = bool
  default     = true
}

variable "iap_authorized_principals" {
  description = "IAM principals granted roles/iap.httpsResourceAccessor in production when enable_iap is true."
  type        = list(string)
  default     = []
}

variable "vpc_access" {
  description = "Optional Direct VPC Egress or Serverless VPC Access Connector configuration for private egress."
  type = object({
    connector = optional(string)
    egress    = optional(string)
    network_interfaces = optional(object({
      network    = optional(string)
      subnetwork = optional(string)
      tags       = optional(list(string))
    }))
  })
  default = null
}

variable "secret_replication_locations" {
  description = "GCP regions for user-managed Secret Manager replication in production."
  type        = list(string)
  default     = ["europe-west3", "europe-west1"]
}

variable "kms_key_name" {
  description = "Optional Cloud KMS CryptoKey resource ID for CMEK encryption of Cloud Run and Secret Manager."
  type        = string
  default     = null
}

variable "min_instance_count" {
  description = "Minimum warm instances in production (1+ avoids cold starts)."
  type        = number
  default     = 1

  validation {
    condition     = var.min_instance_count >= 1
    error_message = "Production min_instance_count should be at least 1 to prevent cold starts."
  }
}

variable "max_instance_count" {
  description = "Maximum instances in production."
  type        = number
  default     = 20
}

variable "cpu_limit" {
  description = "Explicit CPU limit per container instance in production."
  type        = string
  default     = "2"
}

variable "memory_limit" {
  description = "Explicit memory limit per container instance in production."
  type        = string
  default     = "1Gi"
}

variable "health_check_path" {
  description = "Optional HTTP health check path for Cloud Run startup/liveness probes."
  type        = string
  default     = null
}

variable "enable_gcp_data_access_audit_logs" {
  description = "Enable GCP Data Access Audit Logs on run.googleapis.com and secretmanager.googleapis.com."
  type        = bool
  default     = true
}

variable "env_vars" {
  description = "Additional non-sensitive environment variables for the production MCP server."
  type        = map(string)
  default     = {}
}

variable "labels" {
  description = "Additional resource labels for production."
  type        = map(string)
  default     = {}
}
