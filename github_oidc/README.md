# github_oidc

GitHub Actions → AWS without stored keys: workflows exchange GitHub's OIDC token for
short-lived credentials (`sts:AssumeRoleWithWebIdentity`, via
`aws-actions/configure-aws-credentials`).

| Module | Scope | What |
|---|---|---|
| `github_oidc/provider` | once per AWS account | The `token.actions.githubusercontent.com` IAM OIDC provider. Grants nothing on its own. `prevent_destroy`. |
| `github_oidc/role` | one per workflow purpose | A role trusting that provider for **exact** subjects only, plus one inline policy. |

## Rules the role module enforces
- The trust policy always requires the token audience (`sts.amazonaws.com`) and matches
  `sub` with `StringEquals` against an explicit list — never `StringLike`.
- Subjects must be `repo:OWNER/REPO:ref:refs/heads/BRANCH`, `:ref:refs/tags/TAG`,
  `:environment:NAME` or `:pull_request`. Wildcards (`*`, `?`) are rejected: `repo:OWNER/*`
  would let every repository the owner has (and every branch or PR) assume the role.
- Prefer `ref:refs/heads/main` (only merged code) or a protected `environment:` for
  anything that publishes or deploys.

## Example (Terragrunt)
```hcl
inputs = {
  role_name    = "github-shop-product-portfolio-ecr-push"
  provider_arn = dependency.github_oidc.outputs.arn
  subjects     = ["repo:hegarty/shop_product_portfolio:ref:refs/heads/main"]
  policy       = jsonencode({ ... })   # e.g. push to one ECR repository
}
```

## Tests
`terraform -chdir=github_oidc/role test` (mocked AWS provider; no credentials needed).
