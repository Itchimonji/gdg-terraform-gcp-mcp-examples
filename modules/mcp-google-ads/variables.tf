variable "project_id" {
  description = "Google Cloud project ID where the Google Ads MCP Server and supporting resources will be deployed."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a valid GCP project ID (6-30 lowercase letters, digits, or hyphens)."
  }
}

variable "region" {
  description = "Google Cloud region for the Cloud Run v2 service (e.g., europe-west3)."
  type        = string
}

variable "environment" {
  description = "Full environment name (e.g., development, production)."
  type        = string

  validation {
    condition     = contains(["development", "staging", "production"], lower(var.environment))
    error_message = "environment must be one of: development, staging, production."
  }
}

variable "environment_short" {
  description = "Short environment suffix used in resource naming (e.g., dev, stg, prod)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,7}$", lower(var.environment_short)))
    error_message = "environment_short must be 2-8 lowercase alphanumeric characters or hyphens."
  }
}

variable "service_name" {
  description = "Base name for the MCP server resources. Combined with environment_short for resource names."
  type        = string
  default     = "mcp-google-ads"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-_]{1,38}[a-z0-9]$", lower(var.service_name)))
    error_message = "service_name must be 3-40 characters, starting with a letter and ending with an alphanumeric character."
  }
}

variable "service_description" {
  description = "Description attached to the Cloud Run v2 service."
  type        = string
  default     = "Hardened Google Ads MCP Server on Cloud Run (v2)."
}

variable "container_image" {
  description = "Immutable container image URI (preferably pinned by SHA256 digest in production) for the Google Ads MCP Server."
  type        = string

  validation {
    condition     = length(trimspace(var.container_image)) > 0
    error_message = "container_image must not be empty."
  }
}

variable "container_port" {
  description = "Port exposed by the MCP server container."
  type        = number
  default     = 8080

  validation {
    condition     = var.container_port >= 1 && var.container_port <= 65535
    error_message = "container_port must be between 1 and 65535."
  }
}

variable "health_check_path" {
  description = "Optional HTTP path for startup and liveness probes (e.g., /healthz). When null, TCP socket probes on container_port are used."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Access Control, Ingress & IAP
# ------------------------------------------------------------------------------

variable "ingress" {
  description = "Cloud Run v2 ingress setting. Defaults to INGRESS_TRAFFIC_INTERNAL_ONLY. Use INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER when fronting with an External/Internal Application Load Balancer and IAP."
  type        = string
  default     = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  validation {
    condition = contains([
      "INGRESS_TRAFFIC_INTERNAL_ONLY",
      "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER",
      "INGRESS_TRAFFIC_ALL",
    ], var.ingress)
    error_message = "ingress must be one of INGRESS_TRAFFIC_INTERNAL_ONLY, INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER, or INGRESS_TRAFFIC_ALL."
  }
}

variable "authorized_invokers" {
  description = "List of IAM principals granted roles/run.invoker on the Cloud Run service (e.g., group:ads-mcp@example.com, serviceAccount:agent@project.iam.gserviceaccount.com). Public principals (allUsers, allAuthenticatedUsers) are strictly prohibited."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for member in var.authorized_invokers :
      !contains(["allusers", "allauthenticatedusers"], lower(trimspace(member))) &&
      can(regex("^(user|serviceAccount|group|domain|principal|principalSet):.+", member))
    ])
    error_message = "authorized_invokers must never contain allUsers or allAuthenticatedUsers, and every entry must use a valid IAM principal prefix (user:, serviceAccount:, group:, domain:, principal:, principalSet:)."
  }
}

variable "enable_iap" {
  description = "Enable native Identity-Aware Proxy (IAP) on the Cloud Run v2 service. Automatically switches Cloud Run launch_stage to BETA, enables iap.googleapis.com, authorizes the IAP service agent, and binds roles/iap.httpsResourceAccessor."
  type        = bool
  default     = false
}

variable "iap_authorized_principals" {
  description = "List of IAM principals granted roles/iap.httpsResourceAccessor when enable_iap is true. When empty and enable_iap is true, defaults to authorized_invokers. Public principals (allUsers, allAuthenticatedUsers) are strictly prohibited."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for member in var.iap_authorized_principals :
      !contains(["allusers", "allauthenticatedusers"], lower(trimspace(member))) &&
      can(regex("^(user|serviceAccount|group|domain|principal|principalSet):.+", member))
    ])
    error_message = "iap_authorized_principals must never contain allUsers or allAuthenticatedUsers, and every entry must use a valid IAM principal prefix (user:, serviceAccount:, group:, domain:, principal:, principalSet:)."
  }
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

# ------------------------------------------------------------------------------
# Secrets Management (Containers Only - Never Values in State)
# ------------------------------------------------------------------------------

variable "google_ads_secrets" {
  description = "Map of container environment variable names to Secret Manager secret suffixes and pinned versions. Only empty secret containers are provisioned by Terraform; populate secret versions out-of-band."
  type = map(object({
    secret_suffix = string
    version       = optional(string, "latest")
  }))
  default = {
    GOOGLE_ADS_CLIENT_ID = {
      secret_suffix = "oauth-client-id"
      version       = "latest"
    }
    GOOGLE_ADS_CLIENT_SECRET = {
      secret_suffix = "oauth-client-secret"
      version       = "latest"
    }
    GOOGLE_ADS_DEVELOPER_TOKEN = {
      secret_suffix = "developer-token"
      version       = "latest"
    }
    GOOGLE_ADS_REFRESH_TOKEN = {
      secret_suffix = "refresh-token"
      version       = "latest"
    }
  }

  validation {
    condition     = length(var.google_ads_secrets) > 0
    error_message = "google_ads_secrets must define at least one secret."
  }

  validation {
    condition = alltrue([
      for _, cfg in var.google_ads_secrets :
      can(regex("^[a-zA-Z0-9_-]+$", cfg.secret_suffix)) && length(trimspace(cfg.version)) > 0
    ])
    error_message = "Each secret_suffix must match ^[a-zA-Z0-9_-]+$ and version must be non-empty."
  }
}

variable "secret_replication_locations" {
  description = "Optional list of GCP regions for user-managed Secret Manager replication (e.g., [\"europe-west3\", \"europe-west1\"]). When empty, automatic replication is used."
  type        = list(string)
  default     = []
}

variable "kms_key_name" {
  description = "Optional Cloud KMS CryptoKey resource ID for Customer-Managed Encryption Keys (CMEK) on Cloud Run and Secret Manager."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Scaling, Resources & Runtime Configuration
# ------------------------------------------------------------------------------

variable "min_instance_count" {
  description = "Minimum number of Cloud Run container instances."
  type        = number
  default     = 0

  validation {
    condition     = var.min_instance_count >= 0
    error_message = "min_instance_count must be >= 0."
  }
}

variable "max_instance_count" {
  description = "Maximum number of Cloud Run container instances."
  type        = number
  default     = 10

  validation {
    condition     = var.max_instance_count >= 1
    error_message = "max_instance_count must be >= 1."
  }
}

variable "max_instance_request_concurrency" {
  description = "Maximum concurrent requests per Cloud Run instance."
  type        = number
  default     = 80

  validation {
    condition     = var.max_instance_request_concurrency >= 1 && var.max_instance_request_concurrency <= 1000
    error_message = "max_instance_request_concurrency must be between 1 and 1000."
  }
}

variable "cpu_limit" {
  description = "CPU limit allocated per container instance (e.g., \"1\", \"2\")."
  type        = string
  default     = "1"
}

variable "memory_limit" {
  description = "Memory limit allocated per container instance (e.g., \"512Mi\", \"1Gi\")."
  type        = string
  default     = "512Mi"
}

variable "cpu_idle" {
  description = "Whether CPU is only allocated during request processing (true) or always allocated (false)."
  type        = bool
  default     = true
}

variable "startup_cpu_boost" {
  description = "Temporarily boost CPU allocation during container startup to reduce cold-start latency."
  type        = bool
  default     = true
}

variable "request_timeout" {
  description = "Maximum duration allowed for an instance to respond to a request (e.g., \"300s\")."
  type        = string
  default     = "300s"
}

variable "deletion_protection" {
  description = "Prevent accidental deletion or recreation of the Cloud Run v2 service."
  type        = bool
  default     = true
}

variable "env_vars" {
  description = "Additional non-sensitive plaintext environment variables passed to the MCP container. Keys suggesting credentials (SECRET, TOKEN, PASSWORD, PRIVATE_KEY, API_KEY) are rejected; use google_ads_secrets instead."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for key in keys(var.env_vars) :
      !can(regex("(?i)(secret|token|password|private_key|api_key|client_id|credential)", key))
    ])
    error_message = "env_vars must only contain non-sensitive configuration. Mount credentials via google_ads_secrets (Secret Manager) instead."
  }
}

# ------------------------------------------------------------------------------
# Observability, Audit Logging & Platform Controls
# ------------------------------------------------------------------------------

variable "log_level" {
  description = "Structured application log level for the MCP container."
  type        = string
  default     = "INFO"

  validation {
    condition     = contains(["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"], upper(var.log_level))
    error_message = "log_level must be one of DEBUG, INFO, WARNING, ERROR, CRITICAL."
  }
}

variable "enable_audit_logging" {
  description = "Enable structured JSON audit logging in the MCP server container."
  type        = bool
  default     = true
}

variable "enable_gcp_data_access_audit_logs" {
  description = "Configure GCP project-level Data Access Audit Logs (ADMIN_READ, DATA_READ, DATA_WRITE) for run.googleapis.com and secretmanager.googleapis.com."
  type        = bool
  default     = false
}

variable "enable_apis" {
  description = "Automatically enable required Google Cloud APIs via google_project_service."
  type        = bool
  default     = true
}

variable "labels" {
  description = "Additional key/value labels applied to Cloud Run services, revisions, and Secret Manager secrets."
  type        = map(string)
  default     = {}
}
