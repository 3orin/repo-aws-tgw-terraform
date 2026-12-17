output "region" {
  description = "AWS region of the state bucket and the lab."
  value       = var.region
}

output "state_bucket" {
  description = "S3 bucket for Terraform remote state (GitHub variable TF_STATE_BUCKET)."
  value       = aws_s3_bucket.state.bucket
}

output "plan_role_arn" {
  description = "Read-only role for pull-request plans (GitHub variable AWS_PLAN_ROLE_ARN)."
  value       = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  description = "Apply/destroy role for the approval-gated dev environment (GitHub variable AWS_APPLY_ROLE_ARN)."
  value       = aws_iam_role.apply.arn
}
