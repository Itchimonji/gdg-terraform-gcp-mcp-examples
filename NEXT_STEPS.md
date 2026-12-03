# Next Steps — Deployment & Production Hardening Roadmap

This document outlines the recommended sequence of actions to take the **Google Ads MCP Server on Cloud Run (v2)** from validated Terraform code to a live, observable, production-hardened deployment.

---

## Phase 1: Remote State & Project Prerequisites

1. **Create Dedicated GCS Remote State Buckets (One per Environment):**
   - Enable **Uniform Bucket-Level Access (UBLA)**, **Public Access Prevention (`enforced`)**, and **Object Versioning** on each state bucket.
   - Example:
     ```bash
     gcloud storage buckets create gs://<your-dev-tfstate-bucket> \
       --project=<dev-project-id> \
       --location=europe-west3 \
       --uniform-bucket-level-access \
       --public-access-prevention

     gcloud storage buckets update gs://<your-dev-tfstate-bucket> --versioning
     ```
   - Repeat for your production project (`gs://<your-prod-tfstate-bucket>`).
   - Update the `bucket` attribute in `envs/development/backend.tf` and `envs/production/backend.tf` (or supply `-backend-config="bucket=..."` in CI/CD).

2. **Prepare Container Image in Artifact Registry:**
   - Provision a regional Artifact Registry Docker repository (e.g., `europe-west3-docker.pkg.dev/<project>/mcp-servers`).
   - Build and push the Google Ads MCP Server container image.
   - Grant `roles/artifactregistry.reader` to the Cloud Run service agent (or runtime SA if cross-project).
   - **Production best practice:** Pin `container_image` by immutable SHA256 digest (`...@sha256:...`), never `:latest`.

---

## Phase 2: First-Time Development Deployment

1. **Configure Environment Variables:**
   ```bash
   cd envs/development
   cp terraform.tfvars.example terraform.tfvars
   ```
   Fill in `project_id`, `container_image`, and `authorized_invokers` (`group:` or `serviceAccount:` principals — never `allUsers` or `allAuthenticatedUsers`).

2. **Bootstrap Secret Manager Containers First:**
   Terraform intentionally sets `create_version = false` so credentials never enter Terraform state. Create the containers first, then add initial secret versions out-of-band:
   ```bash
   terraform init -backend-config="bucket=<your-dev-tfstate-bucket>"
   terraform apply -target=module.mcp_google_ads.module.secrets

   printf "%s" "<oauth-client-id>"     | gcloud secrets versions add mcp-google-ads-dev-oauth-client-id     --data-file=- --project=<dev-project-id>
   printf "%s" "<oauth-client-secret>" | gcloud secrets versions add mcp-google-ads-dev-oauth-client-secret --data-file=- --project=<dev-project-id>
   printf "%s" "<developer-token>"     | gcloud secrets versions add mcp-google-ads-dev-developer-token     --data-file=- --project=<dev-project-id>
   printf "%s" "<refresh-token>"       | gcloud secrets versions add mcp-google-ads-dev-refresh-token       --data-file=- --project=<dev-project-id>
   ```

3. **Apply Full Stack & Smoke-Test with Authenticated Request:**
   ```bash
   terraform plan
   terraform apply

   SERVICE_URI=$(terraform output -raw service_uri)
   curl -H "Authorization: Bearer $(gcloud auth print-identity-token)" "$SERVICE_URI/healthz"
   ```
   Verify that an **unauthenticated** request returns HTTP `403 Forbidden`.

---

## Phase 3: Production Hardening & Networking

1. **Configure IAP & Load Balancer Ingress:**
   - `envs/production` defaults to `ingress = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"` and `enable_iap = true`.
   - If exposing the MCP server to enterprise users or external agents via a custom domain, add a **Global External Application Load Balancer** with a Serverless NEG pointing to `module.mcp_google_ads.service_name`, managed SSL certificate, and **Cloud Armor** WAF policy.
   - If the MCP server is consumed strictly by internal VPC workloads (e.g., Vertex AI Agent Engine or GKE agents), switch `ingress` to `"INGRESS_TRAFFIC_INTERNAL_ONLY"` and configure Private Service Connect / internal DNS.

2. **Enable Optional CMEK & Private Egress:**
   - Provide `kms_key_name` in `envs/production/terraform.tfvars` to encrypt both Secret Manager secrets and Cloud Run revisions with a Customer-Managed Encryption Key.
   - Configure `vpc_access` (Direct VPC Egress) if outbound traffic to Google Ads APIs must traverse a Cloud NAT with static egress IPs or VPC Service Controls.

3. **Pin Specific Secret Versions (Optional):**
   - For stricter change control in production, override `google_ads_secrets` versions from `"latest"` to explicit numeric versions (e.g., `"1"`, `"2"`) and establish a scheduled Secret Manager rotation policy.

4. **Enable Binary Authorization (Optional):**
   - Add a `binary_authorization` input to `modules/mcp-google-ads` if your organization enforces signed container attestations before Cloud Run revisions can deploy.

---

## Phase 4: CI/CD, Policy-as-Code & Observability

1. **Automated Validation & Security Scanning in CI (GitHub Actions / Cloud Build):**
   - Authenticate via **Workload Identity Federation (WIF)** — never export static JSON service account keys.
   - Gate pull requests on:
     - `terraform fmt -check -recursive`
     - `terraform validate` (module + `envs/development` + `envs/production`)
     - `tflint --recursive` (with `tflint-ruleset-google`)
     - `trivy config .` or `checkov -d .` for IaC misconfiguration checks
     - `terraform plan` comment on PRs, with manual approval before `envs/production` apply.

2. **Observability, SLOs & Alerting:**
   - Create Cloud Monitoring alerting policies for:
     - Cloud Run `5xx` error rate spikes
     - High p95/p99 request latency
     - Container memory / CPU utilization approaching limits
     - Unauthorized (`401`/`403`) invocation anomalies in Cloud Audit Logs.
   - Configure a Log Sink from Cloud Logging to BigQuery or a SIEM for long-term retention of MCP structured audit logs and GCP Data Access Audit Logs (`run.googleapis.com` and `secretmanager.googleapis.com`).

3. **Automated Terraform Tests:**
   - Add native `terraform test` (`*.tftest.hcl`) unit tests under `modules/mcp-google-ads/tests/` to verify variable validations (rejecting `allUsers`, `allAuthenticatedUsers`, and plaintext secret keys in `env_vars`) and IAP preconditions automatically on every PR.
