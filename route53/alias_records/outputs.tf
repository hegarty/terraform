output "fqdns" {
  description = "The records' fully qualified names."
  value       = [for r in aws_route53_record.this : r.fqdn]
}
