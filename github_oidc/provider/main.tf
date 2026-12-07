# The AWS account's single IAM OIDC identity provider for GitHub Actions.
# One per account: every role GitHub Actions assumes (github_oidc/role)
# trusts this provider and pins its own repository/ref subjects. The
# provider grants nothing by itself.
#
# prevent_destroy: deleting it breaks every CI job that pushes to AWS, and
# re-creating it does not restore the roles' trust automatically. Remove the
# lifecycle block deliberately if the account is being decommissioned.
resource "aws_iam_openid_connect_provider" "this" {
  url            = var.url
  client_id_list = var.client_id_list
  tags           = var.tags

  lifecycle {
    prevent_destroy = true
  }
}
