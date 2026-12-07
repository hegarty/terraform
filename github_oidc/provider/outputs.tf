output "arn" {
  description = "Provider ARN, for github_oidc/role's provider_arn."
  value       = aws_iam_openid_connect_provider.this.arn
}

output "url" {
  description = "Issuer URL."
  value       = aws_iam_openid_connect_provider.this.url
}
