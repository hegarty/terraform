variable "domain" {
  type        = string
  description = "Domain to send from, e.g. auth.devmoto.us"
}

variable "mail_from_subdomain" {
  type        = string
  default     = "mail"
  description = "Custom MAIL FROM subdomain (keeps SPF/bounce records off the apex, which another mail provider may own)"
}

variable "senders" {
  description = "SMTP sender identities: IAM user name => the only From address it may use. Access keys are NOT created here (they would land in state); see the consuming repo's script."
  type        = map(string)
  default     = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}
