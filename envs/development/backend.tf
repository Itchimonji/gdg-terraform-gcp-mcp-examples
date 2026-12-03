terraform {
  backend "gcs" {
    # Replace with your dedicated development Terraform state bucket, or override via:
    # terraform init -backend-config="bucket=<your-dev-tfstate-bucket>"
    bucket = "REPLACE_WITH_DEV_TFSTATE_BUCKET"
    prefix = "mcp-google-ads/development"
  }
}
