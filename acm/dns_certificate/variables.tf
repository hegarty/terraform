variable "hostnames" {
  type        = list(string)
  description = "Names on the certificate; the first is the subject"

  validation {
    condition     = length(var.hostnames) >= 1
    error_message = "At least one hostname."
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
