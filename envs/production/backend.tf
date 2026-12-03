terraform {
  backend "gcs" {
    # Replace with your dedicated production Terraform state bucket, or override via:
    # terraform init -backend-config="bucket=<your-prod-tfstate-bucket>"
    bucket = "REPLACE_WITH_PROD_TFSTATE_BUCKET"
    prefix = "mcp-google-ads/production"
  }
}
