variable "name" {
  type        = string
  description = "Name of the function and prefix of every resource, e.g. \"shop-backup-devmoto\""

  validation {
    condition     = can(regex("^[a-z0-9-]{1,48}$", var.name))
    error_message = "name must be 1-48 lowercase letters, digits or hyphens."
  }
}

variable "tenant" {
  type        = string
  description = "Tenant ID: the snapshot's S3 key prefix and the BACKUP_TENANT setting"

  validation {
    condition     = can(regex("^[a-z0-9-]{1,40}$", var.tenant))
    error_message = "tenant must be 1-40 lowercase letters, digits or hyphens."
  }
}

variable "shop" {
  type        = string
  description = "The store's myshopify.com domain"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*\\.myshopify\\.com$", var.shop))
    error_message = "shop must be a <name>.myshopify.com domain."
  }
}

variable "credentials_secret_arn" {
  type        = string
  description = "Secrets Manager secret holding the Dev Dashboard app's {\"client_id\", \"client_secret\"}"
}

variable "backup_bucket_arn" {
  type        = string
  description = "ARN of the bucket snapshots are written to (the function may only PutObject under <tenant>/)"
}

variable "backup_bucket_name" {
  type        = string
  description = "Name of the bucket snapshots are written to"
}

variable "artifact_bucket_name" {
  type        = string
  description = "Bucket holding the Lambda zip (from shop_backup's `make publish`)"
}

variable "artifact_key" {
  type        = string
  description = "Key of the Lambda zip, e.g. shop_backup/<commit>/backup.zip. Changing it deploys that build."
}

variable "schedule_expression" {
  type        = string
  default     = "cron(0 3 * * ? *)"
  description = "EventBridge Scheduler expression, evaluated in schedule_timezone"
}

variable "schedule_timezone" {
  type        = string
  default     = "America/New_York"
  description = "IANA time zone the schedule runs in (the store's)"
}

variable "schedule_enabled" {
  type        = bool
  default     = true
  description = "Set false to pause daily backups without removing anything"
}

variable "memory_size" {
  type        = number
  default     = 512
  description = "Lambda memory (MB). The snapshot is built in memory; CPU scales with memory."
}

variable "timeout_seconds" {
  type        = number
  default     = 600
  description = "Lambda timeout. A run of ~200 products takes ~90 s."
}

variable "log_retention_days" {
  type        = number
  default     = 90
  description = "Retention of the function's log group"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to every resource"
}
