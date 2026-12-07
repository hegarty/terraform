output "role_arn" {
  description = "Role ARN, for the workflow's role-to-assume."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Role name."
  value       = aws_iam_role.this.name
}
