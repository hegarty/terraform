variable "name" {
  type        = string
  description = "ALB and security group name (<= 32 characters)"
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR: the only egress destination (node NodePorts)"
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "Public subnets in at least two AZs"
}

variable "certificate_arn" {
  type        = string
  description = "ACM certificate covering every route hostname (acm/dns_certificate); must reach ISSUED within the validation timeout"
}

variable "routes" {
  description = <<-EOT
    One target group + listener rule per entry, keyed by target group name
    (<= 32 characters, stable: workloads bind to it by name).
      hostname          - Host header to match; must be on certificate_arn; listed in dns_records
      path_patterns     - at most 5 ALB path patterns allowed through; ["/*"] for the whole host
      health_check_path - HTTP path that returns 200 when a backend is healthy
      priority          - listener rule priority (unique, 10-49999)
      strict_paths      - optional, default false: WAF refuses paths containing %, ;, \\ or /..
                          (set for backends that decode and normalise paths, e.g. Keycloak)
    Anything not matched by a route gets the fixed 404 (deny_body).
  EOT
  type = map(object({
    hostname          = string
    path_patterns     = list(string)
    health_check_path = string
    priority          = number
    strict_paths      = optional(bool, false)
  }))

  validation {
    condition     = alltrue([for k, r in var.routes : length(k) <= 32 && length(r.path_patterns) >= 1 && length(r.path_patterns) <= 5 && r.priority >= 10])
    error_message = "Each route: name <= 32 chars, 1-5 path patterns, priority >= 10 (1-9 are reserved for deny rules)."
  }
}

variable "deny_body" {
  type        = string
  default     = "Not Found"
  description = "Body of the fixed 404 for everything not explicitly routed (the post-deploy suite checks for it)"
}

variable "allowed_source_parameter" {
  type        = string
  default     = null
  description = <<-EOT
    Optional. Name of an SSM String parameter (same account and region) holding
    comma-separated IPv4 addresses or CIDRs. When set, the WAF returns 403
    (forbidden_body) to every other source, on every hostname. The module only
    reads it; manage the value outside Terraform. Unset = open to the internet.
  EOT
}

variable "allowed_nat_gateway_ids" {
  type        = list(string)
  default     = []
  description = "With allowed_source_parameter: NAT gateways whose current public IPs are also allowed (workloads in private subnets calling these hostnames)"
}

variable "forbidden_body" {
  type        = string
  default     = "Forbidden"
  description = "Body of the 403 for sources not on the allow-list"
}

variable "ssl_policy" {
  type    = string
  default = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "deletion_protection" {
  type    = bool
  default = true
}

variable "idle_timeout" {
  type    = number
  default = 60
}

variable "tags" {
  type    = map(string)
  default = {}
}
