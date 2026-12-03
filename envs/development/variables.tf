variable "project_id" {
  description = "Google Cloud project ID for the development environment."
  type        = string
}

variable "region" {
  description = "Google Cloud region for the development Cloud Run service."
  type        = string
  default     = "europe-west3"
}

variable "container_image" {
  description = "Container image URI for the Google Ads MCP Server (Artifact Registry recommended)."
  type        = string
}

variable "ingress" {
  description = "Ingress setting for development testing. Defaults to INGRESS_TRAFFIC_ALL (still strictly IAM-authenticated; public access is blocked by the module)."
  type        = string
  default     = "INGRESS_TRAFFIC_ALL"

  validation {
    condition = contains([
      "INGRESS_TRAFFIC_INTERNAL_ONLY",
      "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER",
      "INGRESS_TRAFFIC_ALL",
    ], var.ingress)
    error_message = "ingress must be INGRESS_TRAFFIC_INTERNAL_ONLY, INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER, or INGRESS_TRAFFIC_ALL."
  }
}

variable "authorized_invokers" {
  description = "IAM principals allowed to invoke the development MCP server (e.g., developer group or test agent SA)."
  type        = list(string)
  default     = []
}

variable "enable_iap" {
  description = "Enable Identity-Aware Proxy (IAP) in development for testing IAP-protected flows."
  type        = bool
  default     = false
}

variable "iap_authorized_principals" {
  description = "IAM principals granted roles/iap.httpsResourceAccessor when enable_iap is true."
  type        = list(string)
  default     = []
}

variable "min_instance_count" {
  description = "Minimum instances in development (0 enables scale-to-zero)."
  type        = number
  default     = 0
}

variable "max_instance_count" {
  description = "Maximum instances in development."
  type        = number
  default     = 3
}

variable "cpu_limit" {
  description = "CPU limit per container instance in development."
  type        = string
  default     = "1"
}

variable "memory_limit" {
  description = "Memory limit per container instance in development."
  type        = string
  default     = "512Mi"
}

variable "health_check_path" {
  description = "Optional HTTP health check path for Cloud Run startup/liveness probes."
  type        = string
  default     = null
}

variable "env_vars" {
  description = "Additional non-sensitive environment variables for the development MCP server."
  type        = map(string)
  default     = {}
}

variable "labels" {
  description = "Additional resource labels for development."
  type        = map(string)
  default     = {}
}
