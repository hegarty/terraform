variable "bucket_name" {
  type        = string
  description = "Globally unique name for the S3 bucket"
}

variable "force_destroy" {
  type        = bool
  default     = false
  description = "Allow bucket deletion even when it contains objects"
}

variable "versioning_enabled" {
  type        = bool
  default     = true
  description = "Enable versioning on the bucket"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags to apply to all resources"
}

variable "lifecycle_rules" {
  description = <<-EOT
    Optional lifecycle rules. Each entry:
      id              = string, rule name
      enabled         = bool
      prefix          = optional string, defaults to whole bucket
      transitions     = optional list of { days = number, storage_class = string }
      expiration_days = optional number
  EOT
  type = list(object({
    id      = string
    enabled = bool
    prefix  = optional(string)
    transitions = optional(list(object({
      days          = number
      storage_class = string
    })), [])
    expiration_days = optional(number)
  }))
  default = []
}

variable "object_lock" {
  description = <<-EOT
    Optional S3 Object Lock default retention, applied to every new object
    version: { mode = "GOVERNANCE" | "COMPLIANCE", days = number }.
    Object Lock can only be enabled when the bucket is created, and needs
    versioning. GOVERNANCE lets a principal with s3:BypassGovernanceRetention
    remove a lock; COMPLIANCE cannot be lifted by anyone, including root.
  EOT
  type = object({
    mode = string
    days = number
  })
  default = null

  validation {
    condition     = var.object_lock == null || contains(["GOVERNANCE", "COMPLIANCE"], try(var.object_lock.mode, ""))
    error_message = "object_lock.mode must be GOVERNANCE or COMPLIANCE."
  }
  validation {
    condition     = var.object_lock == null || try(var.object_lock.days, 0) >= 1
    error_message = "object_lock.days must be at least 1."
  }
}

variable "deny_insecure_transport" {
  type        = bool
  default     = false
  description = "Attach a bucket policy denying every request not made over TLS"
}
