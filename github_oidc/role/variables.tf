variable "role_name" {
  description = "IAM role name."
  type        = string
}

variable "description" {
  description = "IAM role description."
  type        = string
  default     = ""
}

variable "provider_arn" {
  description = "ARN of the account's GitHub OIDC provider (github_oidc/provider output arn)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:oidc-provider/token\\.actions\\.githubusercontent\\.com$", var.provider_arn))
    error_message = "provider_arn must be the account's token.actions.githubusercontent.com OIDC provider."
  }
}

variable "subjects" {
  description = <<-EOT
    Exact GitHub OIDC "sub" values allowed to assume the role, e.g.
    "repo:OWNER/REPO:ref:refs/heads/main" or "repo:OWNER/REPO:environment:production".
    Repositories using GitHub's immutable subject format (the repo's
    actions/oidc/customization/sub reports use_immutable_subject: true) send
    "repo:OWNER@OWNER_ID/REPO@REPO_ID:..."; use that form for them. It also
    pins the numeric IDs, so a renamed or re-created repo can't match.
    Wildcards are rejected: a pattern such as "repo:OWNER/*" would let any
    repository (or any branch/PR) assume the role.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.subjects) > 0
    error_message = "At least one subject is required."
  }
  validation {
    condition     = alltrue([for s in var.subjects : !strcontains(s, "*") && !strcontains(s, "?")])
    error_message = "Subjects must not contain wildcards (* or ?)."
  }
  validation {
    condition = alltrue([for s in var.subjects : can(regex(
      "^repo:[A-Za-z0-9_.-]+(@[0-9]+)?/[A-Za-z0-9_.-]+(@[0-9]+)?:(ref:refs/(heads|tags)/[^\\s]+|environment:[^\\s]+|pull_request)$", s
    ))])
    error_message = "Each subject must look like repo:OWNER/REPO (or repo:OWNER@ID/REPO@ID):ref:refs/heads/BRANCH, :ref:refs/tags/TAG, :environment:NAME or :pull_request."
  }
}

variable "audience" {
  description = "Required token audience."
  type        = string
  default     = "sts.amazonaws.com"
}

variable "policy" {
  description = "Inline IAM policy (JSON) granting what the workflow may do. Keep it to one resource where possible."
  type        = string

  validation {
    condition     = can(jsondecode(var.policy))
    error_message = "policy must be valid JSON."
  }
}

variable "policy_name" {
  description = "Name of the inline policy."
  type        = string
  default     = "github-actions"
}

variable "max_session_duration" {
  description = "Maximum session length in seconds (CI jobs rarely need more than an hour)."
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration >= 900 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 900 and 43200 seconds."
  }
}

variable "tags" {
  description = "Tags for the role."
  type        = map(string)
  default     = {}
}
