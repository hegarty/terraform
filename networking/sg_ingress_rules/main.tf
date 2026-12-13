# One TCP ingress rule, from one source security group, on each of several
# security groups. Kept separate from the groups themselves so the rule can
# follow a different lifecycle (e.g. recreated with ephemeral node groups
# while the source - a persistent load balancer - stays).
resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each                     = toset(var.security_group_ids)
  security_group_id            = each.value
  referenced_security_group_id = var.source_security_group_id
  from_port                    = var.from_port
  to_port                      = var.to_port
  ip_protocol                  = "tcp"
  description                  = var.description
}
