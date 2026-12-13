# route53/alias_records

Alias **A** records that point hostnames at an AWS target, typically an ALB (`dns_name`
and `zone_id`). Create and destroy them with the target, so the names always follow
whichever instance exists.

The calling unit's provider decides which account the zone is in. For a zone in another
account, assume a role there that is limited to these names: see
`route53/scoped_record_writer_role`.

| Input | Meaning |
|---|---|
| `zone_id` | Hosted zone ID |
| `records` | `[{name, alias_dns_name, alias_zone_id}]`, names lowercase without trailing dot |
| `evaluate_target_health` | Default `false` |

Output: `fqdns`.
