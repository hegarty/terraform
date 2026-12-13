# An ACM certificate validated by DNS, for hostnames whose zone this account
# cannot write (e.g. a parent zone in another AWS account maintained by
# hand). It creates the certificate only and outputs the validation CNAMEs
# to add; whoever owns the zone adds them once. ACM renews automatically as
# long as those CNAMEs stay in place. The consumer (edge/public_alb) waits
# for issuance.

resource "aws_acm_certificate" "this" {
  domain_name               = var.hostnames[0]
  subject_alternative_names = slice(var.hostnames, 1, length(var.hostnames))
  validation_method         = "DNS"
  tags                      = var.tags

  lifecycle {
    create_before_destroy = true
  }
}
