# Alias A records pointing hostnames at an AWS target (e.g. an ALB). Meant to
# be created and destroyed together with that target, so the hostnames
# always follow whichever instance of it currently exists.
#
# The provider decides WHERE: for a zone in another account, configure the
# calling unit's provider to assume a role there (for example one from
# route53/scoped_record_writer_role, which limits it to exactly these names).

resource "aws_route53_record" "this" {
  for_each = { for r in var.records : r.name => r }

  zone_id = var.zone_id
  name    = each.key
  type    = "A"

  alias {
    name                   = each.value.alias_dns_name
    zone_id                = each.value.alias_zone_id
    evaluate_target_health = var.evaluate_target_health
  }
}
