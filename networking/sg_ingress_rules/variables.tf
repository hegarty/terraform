variable "security_group_ids" {
  type        = list(string)
  description = "Security groups that receive the rule (e.g. every security group EKS nodes carry)"
}

variable "source_security_group_id" {
  type = string
}

variable "from_port" {
  type = number
}

variable "to_port" {
  type = number
}

variable "description" {
  type = string
}
