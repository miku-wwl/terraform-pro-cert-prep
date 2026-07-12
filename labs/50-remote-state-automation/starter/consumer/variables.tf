variable "aws_region" {
  description = "Region emulated by LocalStack."
  type        = string
  default     = "us-east-1"
}

variable "localstack_endpoint" {
  description = "LocalStack edge endpoint."
  type        = string
}

variable "lab_prefix" {
  description = "Unique name prefix for this isolated lab run."
  type        = string
}

variable "backend_bucket_name" {
  description = "Bucket containing the producer state snapshot."
  type        = string
}

variable "lock_table_name" {
  description = "Terraform 1.6 DynamoDB lock table."
  type        = string
}

variable "producer_state_key" {
  description = "Exact S3 key owned by the producer root."
  type        = string
}
