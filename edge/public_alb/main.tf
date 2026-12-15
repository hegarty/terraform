# A persistent, internet-facing ALB owned by Terraform, not by anything in a
# cluster. Workloads attach to its target groups (EKS: AWS Load Balancer
# Controller TargetGroupBinding; ECS: the service's load_balancer block), so
# the public hostname, certificate and DNS survive any runtime teardown,
# rebuild or EKS -> Fargate cutover unchanged.
#
# Exposure is an allow-list: each route forwards only its host + path
# patterns; everything else - including /admin, /realms/master, metrics and
# health paths on the same host - gets a fixed 404 from the ALB itself.

locals {
  hostnames = distinct([for r in values(var.routes) : r.hostname])
}

# ---- certificate -----------------------------------------------------------
# Issued by acm/dns_certificate; its validation CNAMEs are added by whoever
# owns the zone. Waits (up to the timeout) until ACM has issued it, because
# an HTTPS listener can't use a pending certificate.

resource "aws_acm_certificate_validation" "this" {
  certificate_arn = var.certificate_arn

  timeouts {
    create = "15m"
  }
}

# ---- load balancer ---------------------------------------------------------

resource "aws_security_group" "this" {
  name        = "${var.name}-alb"
  description = "Public HTTPS and HTTP redirect for ${var.name}, egress only to NodePorts in the VPC"
  vpc_id      = var.vpc_id
  tags        = var.tags
}

resource "aws_vpc_security_group_ingress_rule" "https" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS from anywhere"
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  description       = "HTTP, redirected to HTTPS"
}

resource "aws_vpc_security_group_egress_rule" "nodeports" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = var.vpc_cidr
  from_port         = 30000
  to_port           = 32767
  ip_protocol       = "tcp"
  description       = "Kubernetes NodePorts (instance targets)"
}

resource "aws_vpc_security_group_egress_rule" "ip_targets" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = var.vpc_cidr
  from_port         = 8080
  to_port           = 8080
  ip_protocol       = "tcp"
  description       = "Future ECS Fargate (ip) targets on the container port"
}

resource "aws_lb" "this" {
  name                       = var.name
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.this.id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true
  enable_deletion_protection = var.deletion_protection
  idle_timeout               = var.idle_timeout
  tags                       = var.tags
}

resource "aws_lb_target_group" "this" {
  for_each             = var.routes
  name                 = each.key
  port                 = 8080 # registered targets carry their own port (NodePort)
  protocol             = "HTTP"
  target_type          = "instance"
  vpc_id               = var.vpc_id
  deregistration_delay = 30

  health_check {
    path                = each.value.health_check_path
    matcher             = "200"
    interval            = 15
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
  }

  tags = merge(var.tags, { Hostname = each.value.hostname })
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      protocol    = "HTTPS"
      port        = "443"
      status_code = "HTTP_301"
    }
  }
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = var.ssl_policy
  certificate_arn   = aws_acm_certificate_validation.this.certificate_arn

  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = var.deny_body
      status_code  = "404"
    }
  }
}

# ALB path patterns match the raw request path, but the backend may decode
# and normalise it: /realms/devmoto/%2e%2e/master/... passes an allow-listed
# prefix and then reaches a denied path. ALB patterns can't contain % or ;,
# so the ALB refuses only literal dot-segments here and the WAF web ACL below
# refuses the encoded shapes on strict_paths hosts.
resource "aws_lb_listener_rule" "deny_traversal" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 1

  condition {
    path_pattern {
      values = ["*/..*"]
    }
  }

  action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = var.deny_body
      status_code  = "404"
    }
  }
}

resource "aws_lb_listener_rule" "route" {
  for_each     = var.routes
  listener_arn = aws_lb_listener.https.arn
  priority     = each.value.priority

  condition {
    host_header {
      values = [each.value.hostname]
    }
  }

  condition {
    path_pattern {
      values = each.value.path_patterns
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this[each.key].arn
  }
}

# ---- WAF: encoded paths on strict hosts ------------------------------------
# Blocks (with the same fixed 404) any request to a strict_paths hostname whose
# RAW path contains %, ;, a backslash or /.. - so no percent-encoded dot,
# slash or backslash, and no matrix parameter, can reach the backend's path
# normaliser. Legitimate Keycloak realm and resource paths contain none.

locals {
  strict_hosts = distinct([for r in values(var.routes) : r.hostname if r.strict_paths])
  allow_list   = var.allowed_source_parameter != null
  allowed_cidrs = local.allow_list ? distinct(compact([
    for c in split(",", nonsensitive(data.aws_ssm_parameter.allowed_sources[0].value)) : trimspace(c)
  ])) : []
  # Bare addresses become /32, so the parameter can hold "203.0.113.7".
  # NAT gateway addresses are added so workloads behind them can call these
  # hostnames (e.g. an app fetching its OIDC issuer's discovery and tokens).
  allowed_ipv4 = distinct(concat(
    [for c in local.allowed_cidrs : strcontains(c, "/") ? c : "${c}/32"],
    [for n in data.aws_nat_gateway.allowed : "${n.public_ip}/32"],
  ))
}

data "aws_nat_gateway" "allowed" {
  for_each = local.allow_list ? toset(var.allowed_nat_gateway_ids) : toset([])
  id       = each.value
}

# ---- WAF: source allow-list (optional) -------------------------------------
# When allowed_source_parameter is set, every request whose source address is
# not in the list gets a fixed 403 before any other rule or listener action
# (HTTP redirects included). The list lives in an SSM String parameter
# (comma-separated IPv4 addresses or CIDRs) that this module only reads, so
# addresses stay out of Git; they are in Terraform state, like every other
# input. allowed_nat_gateway_ids adds those gateways' current public IPs, so
# disposable NATs need no manual update. Missing or empty parameter -> the
# plan fails (closed, not open).

data "aws_ssm_parameter" "allowed_sources" {
  count = local.allow_list ? 1 : 0
  name  = var.allowed_source_parameter
}

resource "aws_wafv2_ip_set" "allowed_sources" {
  count              = local.allow_list ? 1 : 0
  name               = "${var.name}-allowed-sources"
  description        = "Source addresses allowed to reach ${var.name} (from SSM ${var.allowed_source_parameter})"
  scope              = "REGIONAL"
  ip_address_version = "IPV4"
  addresses          = local.allowed_ipv4
  tags               = var.tags

  lifecycle {
    precondition {
      condition = length(local.allowed_ipv4) > 0 && alltrue([
        for c in local.allowed_ipv4 : can(cidrhost(c, 0)) && !strcontains(c, ":") && tonumber(split("/", c)[1]) >= 8
      ])
      error_message = "allowed_source_parameter must hold at least one IPv4 address or CIDR (prefix /8 or longer), comma-separated."
    }
  }
}

resource "aws_wafv2_web_acl" "this" {
  count       = length(local.strict_hosts) > 0 || local.allow_list ? 1 : 0
  name        = "${var.name}-paths"
  description = "Source allow-list and refusal of encoded or dot-segment paths on strict hosts"
  scope       = "REGIONAL"
  tags        = var.tags

  default_action {
    allow {}
  }

  custom_response_body {
    key          = "not_found"
    content      = var.deny_body
    content_type = "TEXT_PLAIN"
  }

  custom_response_body {
    key          = "forbidden"
    content      = var.forbidden_body
    content_type = "TEXT_PLAIN"
  }

  dynamic "rule" {
    for_each = local.allow_list ? [1] : []
    content {
      name     = "source-not-allow-listed"
      priority = 0

      action {
        block {
          custom_response {
            response_code            = 403
            custom_response_body_key = "forbidden"
          }
        }
      }

      statement {
        not_statement {
          statement {
            ip_set_reference_statement {
              arn = aws_wafv2_ip_set.allowed_sources[0].arn
            }
          }
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.name}-source-not-allowed"
        sampled_requests_enabled   = true
      }
    }
  }

  dynamic "rule" {
    for_each = length(local.strict_hosts) > 0 ? [1] : []
    content {
      name     = "encoded-paths-on-strict-hosts"
      priority = 1

      action {
        block {
          custom_response {
            response_code            = 404
            custom_response_body_key = "not_found"
          }
        }
      }

      statement {
        and_statement {
          statement {
            regex_match_statement {
              regex_string = "^(${join("|", [for h in local.strict_hosts : replace(h, ".", "\\.")])})(:443)?$"
              field_to_match {
                single_header {
                  name = "host"
                }
              }
              text_transformation {
                priority = 0
                type     = "LOWERCASE"
              }
            }
          }
          statement {
            regex_match_statement {
              regex_string = "[%;\\\\]|/\\.\\."
              field_to_match {
                uri_path {}
              }
              text_transformation {
                priority = 0
                type     = "NONE"
              }
            }
          }
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.name}-encoded-paths"
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.name}-paths"
    sampled_requests_enabled   = true
  }
}

resource "aws_wafv2_web_acl_association" "this" {
  count        = length(aws_wafv2_web_acl.this)
  resource_arn = aws_lb.this.arn
  web_acl_arn  = aws_wafv2_web_acl.this[0].arn
}

# No DNS records here: the zone may belong to another account. Output
# dns_records lists what to add.
