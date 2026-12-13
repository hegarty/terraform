output "alb_arn" {
  value = aws_lb.this.arn
}

output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "security_group_id" {
  value       = aws_security_group.this.id
  description = "Reference this from node security groups to admit the ALB to NodePorts"
}

output "https_listener_arn" {
  value = aws_lb_listener.https.arn
}

output "target_groups" {
  value       = { for k, tg in aws_lb_target_group.this : k => { arn = tg.arn, name = tg.name } }
  description = "Target groups by name (workloads bind by name)"
}

output "certificate_arn" {
  value = aws_acm_certificate_validation.this.certificate_arn
}

output "alb_zone_id" {
  value       = aws_lb.this.zone_id
  description = "The ALB's canonical hosted zone ID, used for Route 53 alias records"
}

output "dns_records" {
  description = "One record per hostname to add to its zone: a CNAME to the ALB, or a Route 53 alias A record (alias_zone_id + value)"
  value = [
    for h in local.hostnames : {
      name          = h
      type          = "CNAME"
      value         = aws_lb.this.dns_name
      alias_zone_id = aws_lb.this.zone_id
    }
  ]
}
