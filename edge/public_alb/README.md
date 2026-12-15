# edge/public_alb

Persistent internet-facing ALB in front of an ACM certificate (from `acm/dns_certificate`), with
an allow-list of host/path routes to `instance` target groups. Everything not
routed gets a fixed 404. Literal `/..` is refused by the ALB; on `strict_paths` routes a WAF
web ACL also refuses `%`, `;` and `\\` in the raw path (ALB patterns can't express
them, and backends such as Keycloak decode and normalise paths). Same 404 body either way.

**Source allow-list (optional, v1.1.0).** Set `allowed_source_parameter` to the name of an
SSM String parameter holding comma-separated IPv4 addresses or CIDRs; the WAF then returns
403 (`forbidden_body`) to every other source on every hostname, before any routing or
redirect. The module only reads the parameter (addresses stay out of Git; they are in
Terraform state). A missing parameter, an empty list, IPv6, or a prefix shorter than /8
fails the plan. `allowed_nat_gateway_ids` adds those NAT gateways' current public IPs, so
workloads in private subnets can still call these hostnames. Change the list by updating the parameter and the IP set (or re-applying).

Built for runtime-independent public endpoints (shop_docs ADR-0019): the cluster
or ECS service attaches to the target groups; the hostname and certificate never
move. The module writes no DNS: `dns_records` lists one CNAME (or alias A) per
hostname for the zone owner to add.
