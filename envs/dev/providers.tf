provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "repo-aws-tgw-terraform"
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}
