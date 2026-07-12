variable "aws_region" {
  description = "Region emulated by LocalStack."
  type        = string
  default     = "us-east-1"
}

variable "localstack_endpoint" {
  description = "LocalStack edge endpoint."
  type        = string
}

variable "backend_bucket_name" {
  description = "Globally unique S3 state bucket name for this lab run."
  type        = string
}

variable "lock_table_name" {
  description = "DynamoDB table used by the Terraform 1.6 S3 backend."
  type        = string
}
