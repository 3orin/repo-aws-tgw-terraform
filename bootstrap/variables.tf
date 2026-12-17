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
