output "certificate_arn" {
  value = aws_acm_certificate.this.arn
}

output "validation_records" {
  description = "CNAMEs to add to the DNS zone (by hand, if it is not in this account); keep them for automatic renewal"
  value = [
    for o in aws_acm_certificate.this.domain_validation_options : {
      for_hostname = o.domain_name
      name         = o.resource_record_name
      type         = o.resource_record_type
      value        = o.resource_record_value
    }
  ]
}
