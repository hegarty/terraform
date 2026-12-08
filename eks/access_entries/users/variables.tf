variable "cluster_name" {
  type = string
}

variable "principal_arn" {
  type = string
}

variable "policy_arn" {
  type = string
}

variable "access_scope_type" {
  type = string
}

variable "kubernetes_groups" {
  description = "Kubernetes groups for the principal, bound by separate RBAC. Default: none."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for g in var.kubernetes_groups : !startswith(g, "system:")])
    error_message = "system: groups are reserved by Kubernetes (system:masters would be cluster-admin)."
  }
}
