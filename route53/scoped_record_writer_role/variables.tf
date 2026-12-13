variable "role_name" {
  description = "Name of the IAM role created in the zone's account."
  type        = string
}

variable "hosted_zone_id" {
  description = "Route 53 hosted zone the role may change (ID only, e.g. Z01087331AJV5PD2TAFOC)."
  type        = string
}

variable "record_names" {
  description = "Exact record names the role may change: lowercase, no trailing dot (Route 53's normalized form)."
  type        = list(string)

  validation {
    condition     = length(var.record_names) > 0 && alltrue([for n in var.record_names : n == lower(n) && !endswith(n, ".") && !strcontains(n, "*")])
    error_message = "record_names must be non-empty, lowercase, without a trailing dot and without wildcards."
  }
}

variable "record_types" {
  description = "Record types the role may change."
  type        = list(string)
  default     = ["A", "AAAA"]
}

variable "change_actions" {
  description = "ChangeResourceRecordSets actions the role may use."
  type        = list(string)
  default     = ["CREATE", "UPSERT", "DELETE"]
}

variable "trusted_principal_arns" {
  description = "Exact IAM role ARNs (in other accounts of the organization) allowed to assume the role."
  type        = list(string)
}

variable "principal_org_id" {
  description = "AWS Organizations ID the assuming principals must belong to."
  type        = string
}

variable "max_session_duration" {
  description = "Maximum session length in seconds."
  type        = number
  default     = 3600
}

variable "tags" {
  description = "Tags for the role."
  type        = map(string)
  default     = {}
}
