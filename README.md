# [Title Replacement] GDG Terraform Template

[![Google Developer Experts](https://img.shields.io/badge/Google%20Developer-Expert%20(Cloud)-4285F4?logo=google&logoColor=white)](https://developers.google.com/community/experts)
[![GDG Cloud Berlin](https://img.shields.io/badge/GDG%20Cloud-Berlin-4285F4?logo=google&logoColor=white)](https://gdg.community.dev/gdg-cloud-berlin/)
[![GDG Berlin](https://img.shields.io/badge/GDG-Berlin-EA4335?logo=google&logoColor=white)](https://gdg.community.dev/gdg-berlin/)
[![GDG on Campus SRH Berlin](https://img.shields.io/badge/GDG%20on%20Campus-SRH%20Berlin-FBBC04?logo=google&logoColor=white)](https://gdg.community.dev/gdg-on-campus-srh-berlin-university-of-applied-sciences-berlin-germany/)
[![Google Cloud](https://img.shields.io/badge/Google%20Cloud-Platform-34A853?logo=googlecloud&logoColor=white)](https://cloud.google.com/)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.5-844FBA?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![Google Terraform Modules](https://img.shields.io/badge/Google%20Terraform-Modules-EA4335?logo=googlecloud&logoColor=white)](https://github.com/terraform-google-modules)
[![Gemini CLI](https://img.shields.io/badge/Gemini%20CLI-AI%20Skills%20Enabled-1A73E8?logo=google&logoColor=white)](https://github.com/google-gemini/gemini-cli)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)

> **Standardized GitHub Template Repository for Google Developer Expert (GDE) talks, technical workshops, and Google Developer Groups (GDG) community sessions.**  
> *Architected for clean environment isolation, modular reusable components, Google Cloud security best practices, and AI-accelerated workflows with Gemini CLI.*

---

**Speaker Deck Profile:** [speakerdeck.com/itchimonji](https://speakerdeck.com/itchimonji)  
**Google Developer Expert Profile:** [g.dev/patrickeichler](https://g.dev/patrickeichler)  
**LinkedIn Profile:** [linkedin.com/in/patrick-eichler](https://www.linkedin.com/in/patrick-eichler/)  
**GDG Community Berlin:** [gdg.community.dev/gdg-cloud-berlin](https://gdg.community.dev/gdg-cloud-berlin/)  
**Google Cloud Platform:** [cloud.google.com](https://cloud.google.com/)

---

## Repository Purpose & Vision

Delivering live cloud infrastructure demonstrations and community workshops requires a balance between **speed, educational clarity, and production realism**. Trivial "single-folder" Terraform scripts often encourage anti-patterns (such as overprivileged service accounts, missing state locking, or hardcoded project IDs) that fail outside of toy demos.

This repository serves as a **production-ready golden template** for all upcoming Google Developer Expert (GDE) and GDG talks:

1. **Folder-Based IaC Architecture:** Enforces physical environment separation (`envs/`) and reusable building blocks (`modules/`), eliminating state collision and blast-radius risks during live demos.
2. **Self-Contained & Sandbox-Friendly:** Runs out of the box in standard Google Cloud projects and sandbox environments without requiring pre-existing enterprise landing zones or complex organization-level hierarchies.
3. **Least Privilege by Default:** Demonstrates zero-trust IAM bindings, dedicated non-default service accounts, and resource-level permission scoping.
4. **Automated API Enablement:** Self-provisions required Google Cloud service APIs in code, eliminating manual console clicks for workshop attendees.
5. **AI-Assisted IaC Authoring:** Pre-configured with [Google Developer Skills](https://github.com/google/skills) via Git submodules for terminal-native architecture validation and code scaffolding with the **Gemini CLI**.
6. **Turnkey Workshop Experience:** Clear step-by-step guidance for speakers, attendees, and contributors to initialize, apply, verify, and cleanly tear down workloads without unexpected Google Cloud charges.

---

## Standard Folder-Based Terraform Architecture

Every repository created from this template follows an explicit **folder-based layout** rather than Terraform workspaces. This pattern ensures clean state separation, makes multi-project targeting straightforward, and keeps code transparent during presentations.

```text
gdg-terraform-template/
├── .gemini/
│   └── skills/google-skills/     # Google Developer Skills submodule for Gemini CLI
├── .gitignore                    # Comprehensive Terraform, Python, archive, & OS ignore rules
├── .gitmodules                   # Submodule configuration for Google Cloud Developer Skills
├── README.md                     # Workshop documentation & session guide
└── examples/
    └── <workload-name>/          # Concrete workload (e.g., cloud-function, cloud-run, gke)
        ├── envs/
        │   ├── development/      # Development environment (independent state & config)
        │   │   ├── backend.tf    # Dedicated GCS backend bucket & prefix for dev
        │   │   ├── main.tf       # Module composition & dev parameter values
        │   │   ├── outputs.tf    # Outputs exported from dev deployment
        │   │   ├── variables.tf  # Environment variable declarations & defaults
        │   │   └── versions.tf   # Pinned Terraform & Google provider constraints
        │   └── production/       # Production environment (independent state & config)
        │       ├── backend.tf    # Dedicated GCS backend bucket & prefix for prod
        │       ├── main.tf       # Module composition & prod parameter values
        │       ├── outputs.tf    # Outputs exported from prod deployment
        │       ├── variables.tf  # Environment variable declarations & defaults
        │       └── versions.tf   # Pinned Terraform & Google provider constraints
        └── modules/
            ├── <component-a>/    # Reusable module wrapper (e.g., bucket, pubsub, vpc)
            │   ├── iam.tf        # Least-privilege IAM roles & service account bindings
            │   ├── main.tf       # Resource definitions (CFT modules or Google provider resources)
            │   ├── outputs.tf    # Module outputs exposed to environment manifests
            │   ├── services.tf   # Automated Google API enablement (google_project_service)
            │   ├── variables.tf  # Input parameters & validation rules
            │   └── README.md     # Module documentation, inputs, and outputs
            └── <component-b>/    # Additional decoupled workload module (e.g., cloud_function)
```

### Why a Folder-Based Structure Over Workspaces?

| Feature | Folder-Based Structure (`envs/dev`, `envs/prod`) | Monolithic / Workspace-Based |
| :--- | :--- | :--- |
| **Blast Radius Containment** | ✅ **Complete.** State files, backend buckets, and configs are physically separated. | ❌ High risk of accidental modifications across environments. |
| **Project & Credential Isolation** | ✅ Different environments can target distinct Google Cloud projects without conditionals. | ⚠️ Requires complex HCL ternary logic (`terraform.workspace == "prod" ? ... : ...`). |
| **Backend State Storage** | ✅ Dedicated GCS state buckets or distinct paths per environment. | ⚠️ Shared bucket with path partitioning; single point of failure. |
| **Clarity During Live Demos** | ✅ Immediate transparency: `cd envs/development && terraform apply`. | ❌ Requires remembering workspace CLI switches (`terraform workspace select`). |
| **Modular Reusability** | ✅ Decoupled modules under `modules/` can be independently tested and shared. | ⚠️ Tightly coupled resources mixed with environment logic. |

### Standard File Conventions

- **`backend.tf`:** Configures remote state storage in a Google Cloud Storage (`gcs`) bucket. Each environment (`dev`, `prod`) uses an isolated bucket or unique state prefix.
- **`versions.tf`:** Pins minimum Terraform version (`>= 1.5.0`) and official provider versions (`hashicorp/google`, `hashicorp/google-beta`, `hashicorp/random`).
- **`main.tf` (in `envs/`):** Composes modules from `../../modules/<component>` using explicit `locals` for naming, region, and target project ID.
- **`services.tf` (in `modules/`):** Automatically enables required Google APIs via `google_project_service` with `disable_on_destroy = false` so attendees don't encounter API-disabled errors.
- **`iam.tf` (in `modules/`):** Defines dedicated workload service accounts and non-authoritative IAM member bindings (`google_*_iam_member`). Never grants primitive `Owner` or `Editor` roles.
- **`outputs.tf`:** Exposes critical attributes (URIs, resource IDs, bucket names) required for verification and testing during live presentations.

---

## Cloud Architecture & Security Best Practices

Workshops and examples derived from this template emphasize enterprise-grade security habits from day one:

### 1. Self-Contained API Enablement (`services.tf`)
Never assume a workshop participant has pre-enabled Google Cloud APIs in their project. Each module manages its required APIs automatically:

```hcl
# modules/<component>/services.tf
resource "google_project_service" "required_apis" {
  for_each = toset([
    "run.googleapis.com",
    "cloudbuild.googleapis.com",
    "storage.googleapis.com",
  ])

  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}
```

### 2. Principle of Least Privilege (PoLP)
- **Dedicated Service Accounts:** Every workload runs under a dedicated, purpose-built service account (e.g., `sa-<service>-<env>`).
- **No Default Service Accounts:** Never bind IAM roles to the default Compute Engine or App Engine service accounts.
- **Granular Roles:** Prohibit primitive roles (`roles/owner`, `roles/editor`). Use specific, granular roles (e.g., `roles/storage.objectUser`, `roles/run.invoker`).
- **Non-Authoritative Bindings:** Always use `*_iam_member` resources instead of `*_iam_binding` or `*_iam_policy` to prevent wiping out other permissions in the project.

### 3. Storage & Data Security
- **Uniform Bucket-Level Access (UBLA):** Enforce `uniform_bucket_level_access = true` on all Google Cloud Storage buckets.
- **Public Access Prevention:** Enforce `public_access_prevention = "enforced"` on data buckets.
- **Object Versioning:** Enable versioning (`versioning = true`) to safeguard against accidental overwrites.

### 4. GCP Naming Rules & Input Sanitization
- Google Cloud service accounts and Cloud Storage buckets **strictly prohibit underscores (`_`)**.
- Always sanitize input strings using:
  ```hcl
  locals {
    clean_name = replace(lower(var.name), "_", "-")
  }
  ```

### 5. Secrets Management
- Never commit `.tfvars` containing secrets, tokens, or credentials.
- Use **Google Secret Manager** (`google_secret_manager_secret`) to inject sensitive values at runtime.

---

## Quickstart: Using This Template for Your Workshop

Follow these steps to create a new repository for your upcoming presentation, workshop, or sample workload:

### 1. Create Repository from Template

Click the green **"Use this template"** button at the top of this GitHub repository, or initialize it via the GitHub CLI:

```bash
gh repo create my-gde-workshop \
  --template Itchimonji/gdg-terraform-template \
  --public \
  --clone

cd my-gde-workshop
```

### 2. Initialize Submodules

Initialize the bundled Google Developer Skills submodule:

```bash
git submodule update --init --recursive
```

### 3. Customize Session Details

1. Replace `[Title Replacement]` and update the badges in `README.md` for your specific event (e.g., *GDG DevFest*, *GDG Cloud Meetup*, or *Community Days*).
2. Create your workload folder under `examples/<your-workload>/`:
   ```bash
   mkdir -p examples/<your-workload>/{envs/development,envs/production,modules/<component>}
   ```

### 4. Author Infrastructure Modules

Create reusable, parameter-driven modules under `modules/` and wire them into `envs/development/main.tf`:

```hcl
# examples/<your-workload>/envs/development/main.tf
locals {
  project_id        = "gdg-cloud-demo-dev"
  environment       = "development"
  environment_short = "dev"
  region            = "europe-west3"
}

module "storage" {
  source = "../../modules/storage"

  project_id  = local.project_id
  environment = local.environment
  env_short   = local.environment_short
  region      = local.region
}
```

### 5. Deploy & Demonstrate

Authenticate with Google Cloud using Application Default Credentials (ADC):

```bash
# Authenticate gcloud CLI
gcloud auth login
gcloud auth application-default login

# Target your development environment
cd examples/<your-workload>/envs/development

# Initialize Terraform providers and backend
terraform init

# Check formatting and syntax validation
terraform fmt -check
terraform validate

# Review deployment plan
terraform plan

# Apply infrastructure live during your talk
terraform apply
```

### 6. Clean Teardown (Cost Protection)

Always provide explicit teardown instructions so attendees and organizers don't leave billable resources running after the demo:

```bash
# Navigate to the deployed environment
cd examples/<your-workload>/envs/development

# (Optional) Clean up storage objects if force_destroy is disabled
BUCKET_NAME=$(terraform output -raw bucket_name)
gcloud storage rm --recursive "gs://$BUCKET_NAME/**"

# Destroy all provisioned infrastructure
terraform destroy -auto-approve
```

---

## Enhancing IaC with Gemini CLI & Google Skills

Modern cloud engineering is accelerated with AI developer assistants. This repository integrates official [Google Cloud Skills](https://github.com/google/skills) via Git submodules (`.gemini/skills/google-skills`) to work seamlessly with the **Gemini CLI**.

### Why Use Gemini CLI with Google Skills?

- **Architecture & Pattern Lookup:** Instantly query best practices for Cloud Run, Cloud Functions, GKE, BigQuery, and VPC Service Controls directly from your terminal.
- **IAM Least Privilege Checks:** Analyze Terraform IAM bindings before running `terraform apply` to ensure compliance with security policies.
- **Rapid Module Scaffolding:** Generate verified Terraform modules that follow Google Cloud standards in seconds.
- **Live Demo Troubleshooting:** Diagnose quota issues, API permission errors, or provider syntax bugs in real time during a session.

### Installation & Setup

1. Install the Gemini CLI globally via `npm`:
   ```bash
   npm install -g @google/gemini-cli
   ```

2. Verify that Google Skills are recognized:
   ```bash
   gemini-cli --help
   ```

Once installed, Gemini CLI automatically recognizes skills located under `.gemini/skills/` to provide grounded, expert guidance on Google Cloud and Terraform architecture.

### Example Gemini CLI Prompts for Speakers & Attendees

```bash
# Ask for architecture guidance
gemini "How should I structure a least-privilege service account for Cloud Run invoking Cloud Tasks?"

# Validate Terraform code
gemini "Review examples/cloud-function/modules/bucket/main.tf against Google Cloud security benchmarks."

# Scaffold a new module
gemini "Generate a Terraform module for a Cloud Pub/Sub topic with a dead-letter queue and least-privilege IAM."
```

---

## Essential References & Further Reading

Curated links and documentation for cloud architects, Google Developer Experts, and workshop attendees:

### Google Cloud Architecture & Best Practices
- [Google Cloud Architecture Framework](https://cloud.google.com/architecture/framework) – Guidance across System Design, Operational Excellence, Security, Reliability, and Cost Optimization.
- [Google Cloud Architecture Center](https://cloud.google.com/architecture) – Reference architectures, blueprints, and diagrams.
- [Google Cloud Free Tier & Products](https://cloud.google.com/free) – Understand free-tier quotas and cost protections for community workshops.
- [Google Cloud Pricing Calculator](https://cloud.google.com/products/calculator) – Estimate deployment costs for live workshops and enterprise workloads.

### Terraform on Google Cloud
- [Official Google Terraform Modules on GitHub](https://github.com/terraform-google-modules) – Open-source community modules for VPCs, GKE, Cloud Storage, Serverless, and IAM.
- [Cloud Foundation Toolkit (CFT)](https://cloud.google.com/foundation-toolkit) – Modular, security-reviewed Terraform components from Google.
- [Terraform Google Provider Documentation](https://registry.terraform.io/providers/hashicorp/google/latest/docs) – Official HashiCorp provider reference for all Google Cloud resources.
- [Best Practices for Using Terraform with Google Cloud](https://cloud.google.com/docs/terraform/best-practices-for-terraform) – Google Cloud's official operational and style guide for IaC.

### IaC Quality, Linting & Security Tools
- [TFLint](https://github.com/terraform-linters/tflint) & [TFLint Ruleset for Google](https://github.com/terraform-linters/tflint-ruleset-google) – Pluggable Terraform linter that detects invalid GCP resource attributes.
- [Trivy](https://github.com/aquasecurity/trivy) – Vulnerability and misconfiguration scanner for Terraform and container images.
- [Checkov](https://github.com/bridgecrewio/checkov) – Static analysis and policy-as-code tool for cloud infrastructure.
- [Infracost](https://www.infracost.io/) – Cloud cost estimates for Terraform in pull requests and terminal output.
- [terraform-docs](https://terraform-docs.io/) – Automated generator of README documentation and inputs/outputs tables for Terraform modules.

### Developer Community & GDE Resources
- [Google Developer Experts (GDE) Directory](https://developers.google.com/community/experts/directory) – Connect with certified experts in Google Cloud and beyond.
- [Google Developer Groups (GDG) Platform](https://gdg.community.dev/) – Find local developer communities and global events.
- [GDG Cloud Berlin](https://gdg.community.dev/gdg-cloud-berlin/) – Official community page for Google Cloud Berlin events.
- [GDG Berlin](https://gdg.community.dev/gdg-berlin/) – Berlin's flagship developer group covering Android, Web, Cloud, and AI.
- [GDG on Campus SRH Berlin](https://gdg.community.dev/gdg-on-campus-srh-berlin-university-of-applied-sciences-berlin-germany/) – Student developer community at SRH Berlin University of Applied Sciences.
- [Speaker Deck / Itchimonji](https://speakerdeck.com/itchimonji) – Slide decks, architectures, and session recordings by Patrick Eichler (GDE Cloud).
- [Google Skills Repository](https://github.com/google/skills) – Curated agent skills for terminal-based developer productivity.
- [Gemini CLI](https://github.com/google-gemini/gemini-cli) – Interactive developer CLI agent.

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

This template repository is licensed under the **[Apache 2.0 License](LICENSE)**. Feel free to fork, adapt, and use it for your own projects!
