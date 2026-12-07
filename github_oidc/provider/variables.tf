variable "url" {
  description = "OIDC issuer URL for GitHub Actions."
  type        = string
  default     = "https://token.actions.githubusercontent.com"

  validation {
    condition     = startswith(var.url, "https://")
    error_message = "url must be an https:// issuer URL."
  }
}

variable "client_id_list" {
  description = "Audiences GitHub tokens may carry. aws-actions/configure-aws-credentials requests sts.amazonaws.com."
  type        = list(string)
  default     = ["sts.amazonaws.com"]
}

variable "tags" {
  description = "Tags for the provider."
  type        = map(string)
  default     = {}
}
