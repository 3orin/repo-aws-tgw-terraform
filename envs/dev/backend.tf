# Remote state in S3 with S3-native locking (use_lockfile, Terraform >= 1.10; no DynamoDB table).
# Bucket and region are supplied at init time so the account ID isn't hard-coded:
#   terraform init -backend-config="bucket=<TF_STATE_BUCKET>" -backend-config="region=ap-southeast-2"
terraform {
  backend "s3" {
    key          = "envs/dev/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
