variable "aws_region" {
  description = "Region emulated by LocalStack."
  type        = string
  default     = "us-east-1"
}

variable "localstack_endpoint" {
  description = "LocalStack edge endpoint used by the AWS provider only."
  type        = string
}

variable "lab_prefix" {
  description = "Unique name prefix for this isolated lab run."
  type        = string
}
