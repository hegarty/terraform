variable "cluster_name" {
  type = string
}

variable "cluster_endpoint" {
  type = string
}

variable "cluster_ca" {
  type = string
}

variable "region" {
  type = string
}

variable "name" {
  description = "Name of the ClusterRole and ClusterRoleBinding."
  type        = string
}

variable "group" {
  description = "Kubernetes group bound to the role (set on the principal's EKS access entry)."
  type        = string

  validation {
    condition     = !startswith(var.group, "system:")
    error_message = "system: groups are reserved by Kubernetes; use a dedicated group name."
  }
}

variable "rules" {
  description = "API groups and resources to grant read (get/list/watch) on. No wildcards, no Secrets."
  type = list(object({
    api_groups = list(string)
    resources  = list(string)
  }))

  validation {
    condition     = length(var.rules) > 0
    error_message = "at least one rule is required."
  }
  validation {
    condition     = alltrue([for r in var.rules : length(r.api_groups) > 0 && length(r.resources) > 0])
    error_message = "every rule needs at least one API group and one resource."
  }
  validation {
    condition     = alltrue(flatten([for r in var.rules : [for x in concat(r.api_groups, r.resources) : !strcontains(x, "*")]]))
    error_message = "wildcard API groups or resources are not allowed; name each one."
  }
  validation {
    condition     = alltrue(flatten([for r in var.rules : [for x in r.resources : lower(x) != "secrets" && !startswith(lower(x), "secrets/")]]))
    error_message = "this module never grants read on Secrets."
  }
}
