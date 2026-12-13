# route53/scoped_record_writer_role

An IAM role in the account that owns a Route 53 hosted zone. Named roles in other
accounts of the organization can assume it to change **only** the listed record names, of
the listed types, with the listed actions, in **one** zone. Route 53's
`ChangeResourceRecordSets` condition keys enforce this on every request
(`route53:ChangeResourceRecordSetsNormalizedRecordNames`, `...RecordTypes`,
`...Actions`). Every other record in the zone stays out of reach, even for a principal
that can assume the role.

Used by the management account so `eks-prod` can point `auth.`/`app.` (and staging)
`devmoto.us` at an ALB that is created and destroyed with the cluster.

| Input | Meaning |
|---|---|
| `role_name` | Role name |
| `hosted_zone_id` | The one zone the role may change |
| `record_names` | Exact names, lowercase, no trailing dot, no wildcards |
| `record_types` | Default `A`, `AAAA` |
| `change_actions` | Default `CREATE`, `UPSERT`, `DELETE` |
| `trusted_principal_arns` | Exact role ARNs that may assume it (ArnLike, so SSO role paths work) |
| `principal_org_id` | The organization those principals must belong to |

Output: `role_arn`.
