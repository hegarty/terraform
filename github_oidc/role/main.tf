# An IAM role that GitHub Actions workflows assume with
# sts:AssumeRoleWithWebIdentity (aws-actions/configure-aws-credentials), so
# no long-lived AWS keys exist anywhere. The trust policy always requires
# the token audience and pins the exact repository/ref subjects; wildcards
# are rejected by variable validation.
locals {
  issuer = "token.actions.githubusercontent.com"

  trust = {
    Version = "2012-10-17"
    Statement = [{
      Sid       = "GitHubActionsOIDC"
      Effect    = "Allow"
      Principal = { Federated = var.provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${local.issuer}:aud" = var.audience
          "${local.issuer}:sub" = var.subjects
        }
      }
    }]
  }
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  description          = var.description
  assume_role_policy   = jsonencode(local.trust)
  max_session_duration = var.max_session_duration
  tags                 = var.tags
}

resource "aws_iam_role_policy" "this" {
  name   = var.policy_name
  role   = aws_iam_role.this.id
  policy = var.policy
}
