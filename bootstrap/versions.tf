terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Bootstrap state stays local (git-ignored): this stack creates the remote
  # state bucket itself, so it can't keep its own state there on first run.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.repo_name
      Stack     = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}
