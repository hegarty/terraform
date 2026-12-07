mock_provider "aws" {}

run "defaults_target_github_with_sts_audience" {
  command = plan

  assert {
    condition     = aws_iam_openid_connect_provider.this.url == "https://token.actions.githubusercontent.com"
    error_message = "default issuer must be GitHub Actions"
  }
  assert {
    condition     = aws_iam_openid_connect_provider.this.client_id_list == toset(["sts.amazonaws.com"])
    error_message = "default audience must be sts.amazonaws.com"
  }
}

run "rejects_non_https_issuer" {
  command = plan
  variables {
    url = "http://token.actions.githubusercontent.com"
  }
  expect_failures = [var.url]
}
