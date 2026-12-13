# edge/public_alb

Persistent internet-facing ALB in front of an ACM certificate (from `acm/dns_certificate`), with
an allow-list of host/path routes to `instance` target groups. Everything not
routed gets a fixed 404. Literal `/..` is refused by the ALB; on `strict_paths` routes a WAF
web ACL also refuses `%`, `;` and `\\` in the raw path (ALB patterns can't express
them, and backends such as Keycloak decode and normalise paths). Same 404 body either way.

Built for runtime-independent public endpoints (shop_docs ADR-0019): the cluster
or ECS service attaches to the target groups; the hostname and certificate never
move. The module writes no DNS: `dns_records` lists one CNAME (or alias A) per
hostname for the zone owner to add.
