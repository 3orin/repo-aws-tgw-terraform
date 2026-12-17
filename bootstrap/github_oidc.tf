# GitHub Actions gets short-lived AWS credentials via OIDC: no static keys anywhere.

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  # No thumbprint_list: AWS validates GitHub's OIDC endpoint against its own trusted CAs.
}

locals {
  # Immutable-subject form of the OIDC "sub" claim (see variables.tf).
  repo         = "${var.github_owner}@${var.github_owner_id}/${var.repo_name}@${var.repo_id}"
  state_prefix = "${aws_s3_bucket.state.arn}/${var.state_key_prefix}"
}

# ---------- Trust policies ----------

# Plan role: only pull-request runs of this repo.
data "aws_iam_policy_document" "trust_plan" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${local.repo}:pull_request"]
    }
  }
}

# Apply role: only jobs running in the approval-gated GitHub Environment.
data "aws_iam_policy_document" "trust_apply" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${local.repo}:environment:${var.github_environment}"]
    }
  }
}

# ---------- Permissions ----------

data "aws_iam_policy_document" "plan" {
  statement {
    sid = "ReadNetwork"
    actions = [
      "ec2:Describe*",
      "ec2:Get*",
      "ec2:SearchTransitGatewayRoutes",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = ["${local.state_prefix}/*"]
  }

  # plan takes the S3 lock (use_lockfile), so it may write/delete only the lock file.
  statement {
    sid       = "StateLock"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${local.state_prefix}/*.tflock"]
  }
}

data "aws_iam_policy_document" "apply" {
  statement {
    sid       = "ManageNetworkInRegion"
    actions   = ["ec2:*"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.region]
    }
  }

  # The first TGW attachment / EC2 Instance Connect Endpoint in an account
  # creates its service-linked role. Only these two services are allowed.
  statement {
    sid       = "ServiceLinkedRoles"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values = [
        "transitgateway.amazonaws.com",
        "ec2-instance-connect.amazonaws.com",
      ]
    }
  }

  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadWriteState"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${local.state_prefix}/*"]
  }
}

# ---------- Roles ----------

resource "aws_iam_role" "plan" {
  name                 = "${var.repo_name}-gha-plan"
  description          = "GitHub Actions (pull requests): terraform plan"
  assume_role_policy   = data.aws_iam_policy_document.trust_plan.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "plan" {
  name   = "plan"
  role   = aws_iam_role.plan.id
  policy = data.aws_iam_policy_document.plan.json
}

resource "aws_iam_role" "apply" {
  name                 = "${var.repo_name}-gha-apply"
  description          = "GitHub Actions (environment ${var.github_environment}, approval required): terraform apply/destroy"
  assume_role_policy   = data.aws_iam_policy_document.trust_apply.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "apply" {
  name   = "apply"
  role   = aws_iam_role.apply.id
  policy = data.aws_iam_policy_document.apply.json
}
