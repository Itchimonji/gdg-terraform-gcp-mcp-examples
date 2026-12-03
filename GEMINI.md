# GEMINI.md — Repository Context & Engineering Guardrails

This file provides repository-specific architecture context, Terraform standards, security invariants, and workflow conventions for **Gemini CLI** and AI coding assistants working in `gdg-terraform-gcp-mcp-examples`.

---

## 1. Repository Purpose & Layout

This repository contains production-ready, security-hardened Terraform Infrastructure as Code (IaC) examples for running **Model Context Protocol (MCP) Servers on Google Cloud Platform**, starting with the **Google Ads MCP Server on Cloud Run (v2)**.

```text
gdg-terraform-gcp-mcp-examples/
├── GEMINI.md                      # AI assistant instructions & repository guardrails
├── NEXT_STEPS.md                  # Actionable deployment & production-hardening roadmap
├── README.md                      # Project overview, architecture, & quickstart guide
├── .agents/                       # Bundled agent skills (google-skills, terraform, cloud-architect, etc.)
├── modules/
│   └── mcp-google-ads/            # Reusable Cloud Run v2 + SA + Secret Manager + IAP module
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       └── README.md
└── envs/
    ├── development/               # Isolated dev environment (scale-to-zero, IAM-auth testing)
    │   ├── backend.tf
    │   ├── main.tf
    │   ├── outputs.tf
    │   ├── variables.tf
    │   ├── versions.tf
    │   └── terraform.tfvars.example
    └── production/                # Isolated prod environment (IAP, strict ingress, audit logs)
        ├── backend.tf
        ├── main.tf
        ├── outputs.tf
        ├── variables.tf
        ├── versions.tf
        └── terraform.tfvars.example
```

---

## 2. Core Conventions & Pinning Rules

- **Folder-based environment isolation:** Never introduce Terraform workspaces. Keep `envs/development` and `envs/production` physically separated with dedicated GCS backends and independent lockfiles.
- **Terraform & Provider constraints:**
  - `required_version = ">= 1.5.0"`
  - `hashicorp/google` pinned to `~> 7.0`
  - `hashicorp/google-beta` pinned to `~> 7.0`
  - **Compatibility note:** Both `GoogleCloudPlatform/cloud-run/google` (`~> 0.34`) and `GoogleCloudPlatform/secret-manager/google` (`~> 0.10`) currently require `< 8` on the Google providers. Do not bump providers to `8.x` until upstream modules support it.
- **Official Google Modules (Registry sources & pins):**
  - Cloud Run v2: `GoogleCloudPlatform/cloud-run/google//modules/v2` (`~> 0.34`)
  - Service Accounts: `terraform-google-modules/service-accounts/google` (`~> 5.1`)
  - Secret Manager: `GoogleCloudPlatform/secret-manager/google` (`~> 0.10`) — **note the `GoogleCloudPlatform` namespace** (`terraform-google-modules/secret-manager/google` does not exist on the Registry).
- **Lockfiles:** Keep `.terraform.lock.hcl` in root environments (`envs/*`), **never** inside reusable child modules (`modules/*`).
- **GCP naming hygiene:** Always sanitize resource names with `replace(lower(...), "_", "-")`. Enforce the 30-character maximum and no trailing hyphens on GCP Service Account `account_id`s.

---

## 3. Non-Negotiable Security Guardrails

When modifying or extending Terraform code in this repository, **always** preserve these security invariants:

1. **Zero Public Access:**
   - Never grant `roles/run.invoker` or `roles/iap.httpsResourceAccessor` to `allUsers` or `allAuthenticatedUsers`.
   - Keep variable validation rejecting public principals and requiring explicit IAM prefixes (`user:`, `serviceAccount:`, `group:`, `domain:`, `principal:`, `principalSet:`).
2. **Strict Ingress & IAP:**
   - Child module default ingress must remain `INGRESS_TRAFFIC_INTERNAL_ONLY`.
   - Production ingress must remain restricted to `INGRESS_TRAFFIC_INTERNAL_ONLY` or `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`.
   - When `enable_iap = true`, ensure `iap.googleapis.com` is enabled, Cloud Run `launch_stage` is set to `BETA`, and at least one authorized IAP principal is provided (enforced via `terraform_data.security_guardrails` precondition).
3. **Least-Privilege Dedicated Runtime Service Account:**
   - Never use the default Compute Engine service account.
   - In `GoogleCloudPlatform/cloud-run/google//modules/v2`, keep `create_service_account = true` **together with** explicit `service_account = module.runtime_service_account.email`. Upstream logic skips both SA creation and the `data.google_compute_default_service_account` lookup when both are set, avoiding failures in projects where the Compute API or default SA is disabled.
   - Never generate static service account keys (`generate_keys = false`).
   - Grant only `roles/logging.logWriter` at project level and `roles/secretmanager.secretAccessor` scoped strictly to the module's created secrets.
4. **No Secrets in Terraform State or VCS:**
   - Keep `create_version = false` in `module.secrets` so Terraform provisions only empty Secret Manager containers. Secret versions must always be populated out-of-band.
   - Never pass credentials via plaintext `env_vars`; preserve the variable validation rejecting credential-like key names (`SECRET`, `TOKEN`, `PASSWORD`, `PRIVATE_KEY`, `API_KEY`, `CLIENT_ID`, `CREDENTIAL`).
   - Never commit `*.tfvars` files (already excluded in `.gitignore`); update `terraform.tfvars.example` instead.
5. **Automated API Enablement:**
   - Keep `google_project_service` resources with `disable_on_destroy = false` so teardowns do not break sibling workloads in the same project.

---

## 4. Verification Checklist (Required Before Finishing Any IaC Change)

Run formatting and validation across the module and every environment after any `.tf` edit:

```bash
# Format and check formatting
terraform fmt -recursive
terraform fmt -check -recursive

# Validate module and both environments offline (no GCS backend access needed)
for dir in modules/mcp-google-ads envs/development envs/production; do
  (cd "$dir" && terraform init -backend=false -input=false && terraform validate)
done

# Ensure no lockfile is left behind in child modules
rm -f modules/mcp-google-ads/.terraform.lock.hcl
```

If security scanners are installed locally, also run:

```bash
tflint --recursive
trivy config .
```
