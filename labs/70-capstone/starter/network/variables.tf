variable "run_id" {
  description = "Fixture identity written by the runner."
  type        = string
}

variable "localstack_endpoint" {
  description = "Loopback LocalStack edge endpoint."
  type        = string
}

variable "rules_file" {
  description = "Path to the CMDB security-rule export."
  type        = string
  default     = "../rules.csv"
}
