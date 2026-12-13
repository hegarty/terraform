output "identity_arn" {
  value = aws_sesv2_email_identity.this.arn
}

output "smtp_endpoint" {
  value = "email-smtp.${data.aws_region.current.name}.amazonaws.com"
}

output "sender_user_names" {
  value = { for k, u in aws_iam_user.sender : k => u.name }
}

output "dns_records" {
  description = "Records to add to the domain's zone: 3 DKIM CNAMEs, plus MX and SPF TXT for the MAIL FROM subdomain"
  value = concat(
    [for t in aws_sesv2_email_identity.this.dkim_signing_attributes[0].tokens : {
      name  = "${t}._domainkey.${var.domain}"
      type  = "CNAME"
      value = "${t}.dkim.amazonses.com"
    }],
    [
      { name = "${var.mail_from_subdomain}.${var.domain}", type = "MX", value = "10 feedback-smtp.${data.aws_region.current.name}.amazonses.com" },
      { name = "${var.mail_from_subdomain}.${var.domain}", type = "TXT", value = "\"v=spf1 include:amazonses.com ~all\"" },
    ],
  )
}
