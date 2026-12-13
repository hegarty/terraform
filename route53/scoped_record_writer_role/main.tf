# A role in the DNS zone's account that lets named principals in other
# accounts change ONLY the listed records, of the listed types, with the
# listed actions, in ONE hosted zone. Route 53's ChangeResourceRecordSets
# condition keys enforce that per request, so a caller cannot touch any
# other name in the zone (apex, MX, verification records, ...), even
# though it can assume the role.

locals {
  trusted_account_ids = distinct([for a in var.trusted_principal_arns : split(":", a)[4]])
  zone_arn            = "arn:aws:route53:::hostedzone/${var.hosted_zone_id}"
}

data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "NamedPrincipalsInTheOrganization"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "AWS"
      identifiers = [for id in local.trusted_account_ids : "arn:aws:iam::${id}:root"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:PrincipalOrgID"
      values   = [var.principal_org_id]
    }
    # The account root above is only a container; this pins the exact roles.
    # ArnLike, because SSO roles live under a path (aws-reserved/...).
    condition {
      test     = "ArnLike"
      variable = "aws:PrincipalArn"
      values   = var.trusted_principal_arns
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  description          = "Change only ${join(", ", var.record_names)} in ${var.hosted_zone_id}"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = var.max_session_duration
  tags                 = var.tags
}

data "aws_iam_policy_document" "records" {
  statement {
    sid       = "ChangeOnlyTheListedRecords"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [local.zone_arn]
    # ForAllValues is vacuously true for an empty set, so require the keys.
    condition {
      test     = "Null"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = ["false"]
    }
    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = var.record_names
    }
    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsRecordTypes"
      values   = var.record_types
    }
    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsActions"
      values   = var.change_actions
    }
  }

  # Terraform reads the zone and the records it manages, and waits for the
  # change to propagate.
  statement {
    sid       = "ReadTheZone"
    actions   = ["route53:GetHostedZone", "route53:ListResourceRecordSets"]
    resources = [local.zone_arn]
  }
  statement {
    sid       = "WaitForChanges"
    actions   = ["route53:GetChange"]
    resources = ["arn:aws:route53:::change/*"]
  }
}

resource "aws_iam_role_policy" "records" {
  name   = "${var.role_name}-records"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.records.json
}
