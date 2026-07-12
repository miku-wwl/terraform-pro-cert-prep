variable "name_prefix" {
  description = "Unique lowercase prefix assigned by the lab runner."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{2,49}$", var.name_prefix))
    error_message = "name_prefix must contain 3-50 lowercase letters, digits, or hyphens."
  }
}

variable "localstack_endpoint" {
  description = "LocalStack endpoint for the default provider."
  type        = string

  validation {
    condition     = can(regex("^https?://(localhost|127\\.0\\.0\\.1|\\[::1\\]):[0-9]+/?$", var.localstack_endpoint))
    error_message = "This lab only accepts a loopback LocalStack endpoint."
  }
}

variable "recovery_provider_endpoint" {
  description = "Expected endpoint for the recovery provider."
  type        = string

  validation {
    condition     = can(regex("^https?://(localhost|127\\.0\\.0\\.1|\\[::1\\]):[0-9]+/?$", var.recovery_provider_endpoint))
    error_message = "This lab only accepts a loopback recovery endpoint."
  }
}

variable "troubleshooting_endpoint" {
  description = "Deliberately invalid endpoint used by the broken starter."
  type        = string
  default     = "http://localhost:1"
}

variable "primary_region" {
  description = "Region represented by the default provider."
  type        = string
  default     = "us-east-1"
}

variable "recovery_region" {
  description = "Region represented by the aliased provider."
  type        = string
  default     = "us-west-2"
}

variable "common_tags" {
  description = "Tags required on every managed resource."
  type        = map(string)
  default = {
    managed_by = "terraform"
    lab        = "40-provider-auth-alias"
  }
}
