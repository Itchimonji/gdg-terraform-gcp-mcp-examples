# [Draft - Under Construstion] GDG Terraform GCP MCP Examples

[![Google Developer Experts](https://img.shields.io/badge/Google%20Developer-Expert%20(Cloud)-4285F4?logo=google&logoColor=white)](https://developers.google.com/community/experts)
[![GDG Cloud Berlin](https://img.shields.io/badge/GDG%20Cloud-Berlin-4285F4?logo=google&logoColor=white)](https://gdg.community.dev/gdg-cloud-berlin/)
[![GDG Berlin](https://img.shields.io/badge/GDG-Berlin-EA4335?logo=google&logoColor=white)](https://gdg.community.dev/gdg-berlin/)
[![GDG on Campus SRH Berlin](https://img.shields.io/badge/GDG%20on%20Campus-SRH%20Berlin-FBBC04?logo=google&logoColor=white)](https://gdg.community.dev/gdg-on-campus-srh-berlin-university-of-applied-sciences-berlin-germany/)
[![Google Cloud](https://img.shields.io/badge/Google%20Cloud-Platform-34A853?logo=googlecloud&logoColor=white)](https://cloud.google.com/)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.5-844FBA?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![Google Terraform Modules](https://img.shields.io/badge/Google%20Terraform-Modules-EA4335?logo=googlecloud&logoColor=white)](https://github.com/terraform-google-modules)
[![Gemini CLI](https://img.shields.io/badge/Gemini%20CLI-AI%20Skills%20Enabled-1A73E8?logo=google&logoColor=white)](https://github.com/google-gemini/gemini-cli)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)

> **Production-ready, security-hardened Terraform Infrastructure as Code (IaC) examples for running Model Context Protocol (MCP) Servers on Google Cloud Platform.**  
> *Featuring a hardened **Google Ads MCP Server on Cloud Run (v2)** built with official Google Terraform Modules, least-privilege IAM, zero-secret-in-state Secret Manager integration, Identity-Aware Proxy (IAP) support, and Gemini CLI agent skills.*

---

**Speaker Deck Profile:** [speakerdeck.com/itchimonji](https://speakerdeck.com/itchimonji)  
**Google Developer Expert Profile:** [g.dev/patrickeichler](https://g.dev/patrickeichler)  
**LinkedIn Profile:** [linkedin.com/in/patrick-eichler](https://www.linkedin.com/in/patrick-eichler/)  
**GDG Community Berlin:** [gdg.community.dev/gdg-cloud-berlin](https://gdg.community.dev/gdg-cloud-berlin/)  
**Google Cloud Platform:** [cloud.google.com](https://cloud.google.com/)

---

## Architecture Overview

This repository demonstrates how to deploy remote **MCP (Model Context Protocol) Servers** securely on Google Cloud without falling into toy-demo anti-patterns (public Cloud Run endpoints, default Compute Engine service accounts, or credentials committed to Terraform state).

### Key Components (`modules/mcp-google-ads`)

| Component | Official Terraform Module / Resource | Version Pin | Purpose |
| :--- | :--- | :--- | :--- |
| **Cloud Run v2** | `GoogleCloudPlatform/cloud-run/google//modules/v2` | `~> 0.34` | Runs the Google Ads MCP container on Gen2 with configurable ingress, scaling, probes, and native IAP support |
| **Runtime Service Account** | `terraform-google-modules/service-accounts/google` | `~> 5.1` | Dedicated non-default SA (`sa-mcp-google-ads-<env>`) with `roles/logging.logWriter` only at project level |
| **Secret Manager** | `GoogleCloudPlatform/secret-manager/google` | `~> 0.10` | Provisions empty secret containers (`create_version = false`) and scopes `roles/secretmanager.secretAccessor` strictly to those secrets |
| **API Enablement** | `google_project_service` | Provider `~> 7.0` | Automatically enables `run`, `secretmanager`, `iam`, `logging`, and (when IAP is enabled) `iap` APIs |
| **Data Access Audit Logs** | `google_project_iam_audit_config` | Provider `~> 7.0` | Optional GCP Data Access Audit Logs (`ADMIN_READ`, `DATA_READ`, `DATA_WRITE`) on `run.googleapis.com` and `secretmanager.googleapis.com` |

> **Provider compatibility note:** `hashicorp/google` and `hashicorp/google-beta` are pinned to `~> 7.0` to satisfy upstream module constraints (`< 8`).

---

## Folder-Based Terraform Architecture

This repository uses an explicit **folder-based layout** rather than Terraform workspaces to enforce physical state separation, clean multi-project targeting, and transparent live-demo workflows.

```text
gdg-terraform-gcp-mcp-examples/
├── .agents/
│   └── skills/
│       └── google-skills/             # Google Cloud Developer Skills submodule for Gemini CLI
├── .gitignore                         # Ignores .terraform, *.tfstate, *.tfvars, & OS/IDE files
├── .gitmodules                        # Agent skills submodule definitions
├── GEMINI.md                          # AI assistant context, conventions, & security guardrails
├── NEXT_STEPS.md                      # Actionable deployment & production-hardening roadmap
├── README.md                          # Repository overview & quickstart guide
├── modules/
│   └── mcp-google-ads/                # Reusable Google Ads MCP Server Cloud Run v2 module
│       ├── main.tf                    # APIs, runtime SA, Secret Manager, Cloud Run v2, audit logs
│       ├── variables.tf               # Typed inputs with strict security validations
│       ├── outputs.tf                 # Service URI, SA email, secret IDs, IAP status
│       ├── versions.tf                # Pinned Terraform (>= 1.5.0) & Google provider (~> 7.0)
│       └── README.md                  # Detailed module documentation & input/output tables
└── envs/
    ├── development/                   # Development environment (scale-to-zero, IAM-auth testing)
    │   ├── backend.tf                 # Dedicated GCS remote state prefix for development
    │   ├── main.tf                    # Module invocation with dev defaults
    │   ├── outputs.tf                 # Development outputs
    │   ├── variables.tf               # Development variable declarations
    │   ├── versions.tf                # Provider constraints & configuration
    │   └── terraform.tfvars.example   # Example variables (copy to git-ignored terraform.tfvars)
    └── production/                    # Production environment (hardened ingress, IAP, audit logs)
        ├── backend.tf                 # Dedicated GCS remote state prefix for production
        ├── main.tf                    # Module invocation with production hardening
        ├── outputs.tf                 # Production outputs
        ├── variables.tf               # Hardened production variable declarations & validations
        ├── versions.tf                # Provider constraints & configuration
        └── terraform.tfvars.example   # Example variables (copy to git-ignored terraform.tfvars)
```

### Environment Comparison (`development` vs `production`)

| Setting | `envs/development` | `envs/production` |
| :--- | :--- | :--- |
| **Ingress** | `INGRESS_TRAFFIC_ALL` (IAM-authenticated only; never public) | `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER` (strictly internal or LB + IAP) |
| **Identity-Aware Proxy (IAP)** | `false` (optional for dev testing) | `true` (enforced via `BETA` launch stage + IAP P4SA) |
| **Scaling (`min` / `max`)** | `0` / `3` (scale-to-zero) | `1` / `20` (warm instance to avoid cold starts) |
| **Resources (`CPU` / `Memory`)** | `1` vCPU / `512Mi` (`cpu_idle = true`) | `2` vCPU / `1Gi` (`cpu_idle = false`) |
| **Deletion Protection** | `false` | `true` |
| **Secret Replication** | Automatic | User-managed EU (`europe-west3`, `europe-west1`) + optional CMEK |
| **Audit Logging** | Container JSON audit logs (`DEBUG`) | Container JSON audit logs (`INFO`) + GCP Data Access Audit Logs |

---

## Security & Compliance Highlights

1. **Zero Public Access:** Input validations on `authorized_invokers` and `iap_authorized_principals` strictly reject `allUsers` and `allAuthenticatedUsers` and require valid IAM member prefixes (`user:`, `serviceAccount:`, `group:`, `domain:`, `principal:`, `principalSet:`).
2. **Least-Privilege Runtime Identity:** Dedicated service account (`sa-mcp-google-ads-<env>`) with no static keys (`generate_keys = false`), strictly granted `roles/logging.logWriter` at the project level and `roles/secretmanager.secretAccessor` scoped exclusively to the provisioned Google Ads secrets.
3. **Zero Secrets in Terraform State:** Secret Manager containers are created with `create_version = false`. Secret payloads are populated out-of-band and mounted into Cloud Run exclusively via `env_secret_vars`. Validation on `env_vars` rejects credential-like keys (`SECRET`, `TOKEN`, `PASSWORD`, `PRIVATE_KEY`, `API_KEY`, `CLIENT_ID`, `CREDENTIAL`).
4. **IAP Precondition Enforcement:** Enabling `enable_iap = true` activates `iap.googleapis.com`, binds the IAP service agent, and fails fast during plan if no IAP principals are configured.
5. **Automated API Enablement:** Required Google Cloud APIs are enabled automatically with `disable_on_destroy = false`.

See [modules/mcp-google-ads/README.md](modules/mcp-google-ads/README.md) for full module inputs, outputs, and design notes, and [NEXT_STEPS.md](NEXT_STEPS.md) for the step-by-step deployment and production-hardening roadmap.

---

## Quickstart: Validate & Deploy

### 1. Clone & Initialize Submodules

```bash
git clone <your-repo-url>
cd gdg-terraform-gcp-mcp-examples
git submodule update --init --recursive
```

### 2. Authenticate with Google Cloud

```bash
gcloud auth login
gcloud auth application-default login
```

### 3. Configure Development Environment

```bash
cd envs/development
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your GCP project ID, container image, and authorized principals
```

Update the GCS bucket in `envs/development/backend.tf` (or pass `-backend-config="bucket=<your-dev-tfstate-bucket>"` during `terraform init`).

### 4. Bootstrap Secrets Out-of-Band & Deploy

Because Terraform intentionally creates **empty** Secret Manager containers (never storing credentials in state), bootstrap the secrets first, populate their initial versions via `gcloud`, and then apply the full stack:

```bash
# Initialize backend and providers
terraform init -backend-config="bucket=<your-dev-tfstate-bucket>"

# Format and validate
terraform fmt -check -recursive
terraform validate

# Step 1: Create secret containers and runtime SA IAM bindings
terraform apply -target=module.mcp_google_ads.module.secrets

# Step 2: Populate secret versions out-of-band (never commit values!)
printf "%s" "<client-id>"       | gcloud secrets versions add mcp-google-ads-dev-oauth-client-id     --data-file=- --project=<project_id>
printf "%s" "<client-secret>"   | gcloud secrets versions add mcp-google-ads-dev-oauth-client-secret --data-file=- --project=<project_id>
printf "%s" "<developer-token>" | gcloud secrets versions add mcp-google-ads-dev-developer-token     --data-file=- --project=<project_id>
printf "%s" "<refresh-token>"   | gcloud secrets versions add mcp-google-ads-dev-refresh-token       --data-file=- --project=<project_id>

# Step 3: Plan and deploy the Cloud Run v2 MCP Server
terraform plan
terraform apply
```

### 5. Clean Teardown (Cost Protection)

```bash
cd envs/development
terraform destroy
```

> **Note:** Production enables `deletion_protection = true` by default to prevent accidental destruction of the live MCP service.

---

## Enhancing IaC with Gemini CLI & Agent Skills

This repository ships with [`GEMINI.md`](GEMINI.md) and bundled agent skills under `.agents/skills/` (including official [Google Cloud Skills](https://github.com/google/skills)) so AI assistants follow this repository's exact security guardrails and module pinning rules.

```bash
# Install Gemini CLI globally
npm install -g @google/gemini-cli

# Example prompts grounded in GEMINI.md and repo skills
gemini "Review modules/mcp-google-ads/main.tf against Cloud Run zero-trust best practices."
gemini "Add a Cloud Monitoring alert policy for 5xx errors on the production Google Ads MCP Server."
```

---

## Essential References & Further Reading

### Google Cloud Architecture & Security
- [Google Cloud Architecture Framework](https://cloud.google.com/architecture/framework)
- [Cloud Run Security Overview](https://cloud.google.com/run/docs/securing/overview)
- [Configuring IAP for Cloud Run](https://cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run)
- [Secret Manager Best Practices](https://cloud.google.com/secret-manager/docs/best-practices)

### Terraform on Google Cloud
- [Official Google Terraform Modules on GitHub](https://github.com/terraform-google-modules)
- [GoogleCloudPlatform Cloud Run Terraform Module](https://registry.terraform.io/modules/GoogleCloudPlatform/cloud-run/google/latest/submodules/v2)
- [GoogleCloudPlatform Secret Manager Terraform Module](https://registry.terraform.io/modules/GoogleCloudPlatform/secret-manager/google/latest)
- [Terraform Google Provider Documentation](https://registry.terraform.io/providers/hashicorp/google/latest/docs)
- [Best Practices for Using Terraform with Google Cloud](https://cloud.google.com/docs/terraform/best-practices-for-terraform)

### IaC Quality, Linting & Security Tools
- [TFLint](https://github.com/terraform-linters/tflint) & [TFLint Ruleset for Google](https://github.com/terraform-linters/tflint-ruleset-google)
- [Trivy](https://github.com/aquasecurity/trivy)
- [Checkov](https://github.com/bridgecrewio/checkov)
- [Infracost](https://www.infracost.io/)
- [terraform-docs](https://terraform-docs.io/)

### Developer Community & GDE Resources
- [Google Developer Experts (GDE) Directory](https://developers.google.com/community/experts/directory)
- [GDG Cloud Berlin](https://gdg.community.dev/gdg-cloud-berlin/)
- [GDG Berlin](https://gdg.community.dev/gdg-berlin/)
- [GDG on Campus SRH Berlin](https://gdg.community.dev/gdg-on-campus-srh-berlin-university-of-applied-sciences-berlin-germany/)
- [Speaker Deck / Itchimonji](https://speakerdeck.com/itchimonji)

---

## Community & Support

> ### Call for Meetup Locations in Berlin!
>
> **GDG Cloud Berlin is constantly looking for meetup venues and event hosts!**  
> If your company, startup, or co-working space in Berlin can host 30 to 100 cloud developers and would like to support the community with a venue, please get in touch with the organizers:
>
> - **Contact Organizers:** [Reach out via GDG Cloud Berlin Community](https://gdg.community.dev/gdg-cloud-berlin/)

---

## License

This repository is licensed under the **[Apache 2.0 License](LICENSE)**. Feel free to fork, adapt, and use it for your own projects!
