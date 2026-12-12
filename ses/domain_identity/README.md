# ses/domain_identity

SES domain identity (Easy DKIM, RSA 2048), custom MAIL FROM subdomain (MX + SPF),
and per-sender IAM users limited to `ses:SendRawEmail` from one From address.
No access keys are created: derive SMTP credentials out-of-band so nothing secret
enters Terraform state. A new account's SES starts in the sandbox (verified
recipients only) until production access is granted.

No DNS is written: `dns_records` lists the DKIM CNAMEs and the MAIL FROM MX/TXT
for the zone owner to add. The identity verifies once they resolve.
