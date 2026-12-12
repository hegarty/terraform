# acm/dns_certificate

DNS-validated ACM certificate for hostnames whose zone this account doesn't
manage. It creates the certificate and outputs `validation_records` (CNAMEs);
the zone owner adds those once and leaves them in place so renewal stays
automatic. It doesn't wait for issuance: consumers such as `edge/public_alb` do.
