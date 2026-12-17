variable "region" {
  description = "AWS region for the state bucket and the lab."
  type        = string
  default     = "ap-southeast-2"
}

variable "github_owner" {
  description = "GitHub user or organisation that owns the repo."
  type        = string
  default     = "3orin"
}

variable "repo_name" {
  description = "GitHub repository name; also used in resource names."
  type        = string
  default     = "repo-aws-tgw-terraform"
}

# GitHub puts immutable numeric IDs in the OIDC "sub" claim
# (repo:OWNER@OWNER_ID/REPO@REPO_ID:...), so a deleted-and-recreated repo
# with the same name cannot assume these roles. IDs are public, not secrets:
#   gh api users/<owner> --jq .id ;  gh api repos/<owner>/<repo> --jq .id
variable "github_owner_id" {
  description = "Numeric ID of the GitHub owner."
  type        = string
  default     = "159127744"
}

variable "repo_id" {
  description = "Numeric ID of the GitHub repository."
  type        = string
  default     = "1500469933"
}

variable "github_environment" {
  description = "GitHub Environment (with required reviewers) whose jobs may assume the apply role."
  type        = string
  default     = "dev"
}

variable "state_key_prefix" {
  description = "Key prefix in the state bucket that the pipeline roles may use."
  type        = string
  default     = "envs"
}
