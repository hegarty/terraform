output "role_arn" {
  description = "ARN of the role to assume (e.g. a provider assume_role block in the other account)."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Name of the role."
  value       = aws_iam_role.this.name
}
