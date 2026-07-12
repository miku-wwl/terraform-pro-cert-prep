variable "run_id" {
  description = "Fixture identity written by the runner."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.run_id))
    error_message = "run_id may contain only letters, digits, and hyphens."
  }
}

variable "localstack_endpoint" {
  description = "Loopback LocalStack edge endpoint."
  type        = string

  validation {
    condition     = can(regex("^https?://(localhost|127\\.0\\.0\\.1)(:[0-9]+)?$", var.localstack_endpoint))
    error_message = "The capstone accepts only a loopback LocalStack endpoint."
  }
}

variable "rules_file" {
  description = "Path to the CMDB security-rule export."
  type        = string
  default     = "../rules.csv"
}
