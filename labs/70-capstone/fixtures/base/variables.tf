variable "run_id" {
  description = "Unique runner-generated suffix used to isolate fixtures."
  type        = string
}

variable "localstack_endpoint" {
  description = "Loopback LocalStack edge endpoint."
  type        = string
}
