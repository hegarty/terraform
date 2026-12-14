variable "zone_id" {
  description = "Route 53 hosted zone ID the records go in."
  type        = string
}

variable "records" {
  description = "Alias A records to create: name (lowercase, no trailing dot) -> the target's DNS name and canonical hosted zone ID (e.g. an ALB's dns_name and zone_id)."
  type = list(object({
    name           = string
    alias_dns_name = string
    alias_zone_id  = string
  }))

  validation {
    condition     = length(distinct([for r in var.records : r.name])) == length(var.records)
    error_message = "Record names must be unique."
  }
}

variable "evaluate_target_health" {
  description = "Route 53 alias evaluate_target_health."
  type        = bool
  default     = false
}
