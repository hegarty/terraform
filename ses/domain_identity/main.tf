# SES domain identity with Easy DKIM and a custom MAIL FROM subdomain, plus
# one IAM user per sender restricted to SendRawEmail from one address.
# Deliberately no aws_iam_access_key: SMTP credentials are derived from an
# access key created out-of-band and written straight to Secrets Manager, so
# no secret value enters Terraform state.
# No DNS records here (the zone may belong to another account): output
# dns_records lists the DKIM and MAIL FROM records to add.

data "aws_region" "current" {}

resource "aws_sesv2_email_identity" "this" {
  email_identity = var.domain
  tags           = var.tags

  dkim_signing_attributes {
    next_signing_key_length = "RSA_2048_BIT"
  }
}

resource "aws_sesv2_email_identity_mail_from_attributes" "this" {
  email_identity         = aws_sesv2_email_identity.this.email_identity
  mail_from_domain       = "${var.mail_from_subdomain}.${var.domain}"
  behavior_on_mx_failure = "USE_DEFAULT_VALUE"
}

resource "aws_iam_user" "sender" {
  for_each = var.senders
  name     = each.key
  path     = "/ses-smtp/"
  tags     = merge(var.tags, { FromAddress = each.value })
}

resource "aws_iam_user_policy" "sender" {
  for_each = var.senders
  name     = "ses-send-as-${replace(each.value, "@", "-at-")}"
  user     = aws_iam_user.sender[each.key].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "SendFromOneAddress"
      Effect   = "Allow"
      Action   = ["ses:SendRawEmail"]
      Resource = aws_sesv2_email_identity.this.arn
      Condition = {
        StringEquals = { "ses:FromAddress" = each.value }
      }
    }]
  })
}
