variable "aws_region" {
  description = "Region used by the LocalStack AWS provider."
  type        = string
  default     = "us-east-1"
}

variable "localstack_endpoint" {
  description = "LocalStack edge endpoint."
  type        = string
  default     = "http://localhost:4566"
}

variable "legacy_bucket_name" {
  description = "Name of the pre-existing artifact bucket."
  type        = string
}

variable "legacy_role_name" {
  description = "Name of the pre-existing publishing role."
  type        = string
}

