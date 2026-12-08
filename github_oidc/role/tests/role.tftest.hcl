mock_provider "aws" {}

variables {
  role_name    = "example-push"
  provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
  subjects     = ["repo:hegarty/shop_product_portfolio:ref:refs/heads/main"]
  policy       = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"ecr:GetAuthorizationToken\",\"Resource\":\"*\"}]}"
}

run "trust_pins_audience_and_exact_subject" {
  command = plan

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:sub"] == ["repo:hegarty/shop_product_portfolio:ref:refs/heads/main"]
    error_message = "trust policy must pin the exact subject"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:aud"] == "sts.amazonaws.com"
    error_message = "trust policy must require the sts.amazonaws.com audience"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Action == "sts:AssumeRoleWithWebIdentity"
    error_message = "only web-identity assumption is allowed"
  }
  assert {
    condition     = !can(jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringLike)
    error_message = "trust policy must not use pattern matching"
  }
  assert {
    condition     = aws_iam_role.this.max_session_duration == 3600
    error_message = "default session is one hour"
  }
}

run "rejects_wildcard_repository" {
  command = plan
  variables {
    subjects = ["repo:hegarty/*"]
  }
  expect_failures = [var.subjects]
}

run "rejects_wildcard_branch" {
  command = plan
  variables {
    subjects = ["repo:hegarty/shop_product_portfolio:ref:refs/heads/*"]
  }
  expect_failures = [var.subjects]
}

run "rejects_malformed_subject" {
  command = plan
  variables {
    subjects = ["hegarty/shop_product_portfolio"]
  }
  expect_failures = [var.subjects]
}

run "rejects_empty_subjects" {
  command = plan
  variables {
    subjects = []
  }
  expect_failures = [var.subjects]
}

run "rejects_foreign_provider" {
  command = plan
  variables {
    provider_arn = "arn:aws:iam::123456789012:oidc-provider/oidc.eks.us-east-1.amazonaws.com/id/ABC"
  }
  expect_failures = [var.provider_arn]
}

run "allows_environment_and_tag_subjects" {
  command = plan
  variables {
    subjects = ["repo:hegarty/shop_product_portfolio:environment:production", "repo:hegarty/shop_backup:ref:refs/tags/v1.2.3"]
  }
}

run "rejects_invalid_policy_json" {
  command = plan
  variables {
    policy = "not json"
  }
  expect_failures = [var.policy]
}

run "accepts_immutable_subject" {
  command = plan
  variables {
    subjects = ["repo:hegarty@1572067/shop_product_portfolio@1485946124:ref:refs/heads/main"]
  }

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:sub"] == ["repo:hegarty@1572067/shop_product_portfolio@1485946124:ref:refs/heads/main"]
    error_message = "the immutable subject must be pinned exactly"
  }
}

run "rejects_non_numeric_ids" {
  command = plan
  variables {
    subjects = ["repo:hegarty@x/shop_product_portfolio@1485946124:ref:refs/heads/main"]
  }
  expect_failures = [var.subjects]
}
