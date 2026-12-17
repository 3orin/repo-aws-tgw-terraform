# repo-aws-tgw-terraform

Hub-and-spoke AWS networking with Terraform and a GitHub Actions pipeline.

> **Personal demo, built December 2026.** Not production code and not taken from any employer or client.

## What it builds

- Three VPCs (`app`, `shared`, `inspection`) across two Availability Zones
- An AWS Transit Gateway with all three attached; **appliance mode** on the inspection attachment for symmetric flows
- TGW route tables that send spoke-to-spoke traffic through the inspection VPC

AWS Network Firewall is left out to keep costs down; this README will show where it fits.

## Pipeline (GitHub Actions)

- **Pull request:** `terraform fmt -check`, `validate`, tflint, Checkov, `plan` (posted as a PR comment)
- **Merge to `main`:** `apply`, gated by a GitHub Environment with required approval
- **Manual:** `destroy`
- **AWS authentication:** GitHub OIDC to a scoped IAM role. No static AWS keys in the repo or in GitHub secrets.

## Layout

```
bootstrap/        one-off: S3 state bucket, GitHub OIDC provider and IAM role
modules/vpc/      VPC, subnets, route tables
modules/tgw/      Transit Gateway, attachments, TGW route tables
envs/dev/         the deployed environment
.github/workflows/
```

## Cost warning

Transit Gateway attachments are billed per hour and are not in the free tier. Destroy the lab when you're done.

_Work in progress: design notes, diagram and run instructions to follow._
