resource "aws_s3_bucket" "state" {
  bucket        = var.backend_bucket_name
  force_destroy = true

  tags = {
    lab        = "50-remote-state-automation"
    managed_by = "terraform"
    owner      = "platform"
  }
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_dynamodb_table" "locks" {
  name         = var.lock_table_name
  billing_mode = "PAY_PER_REQUEST"

  # TODO: Terraform 1.6 expects one exact, case-sensitive partition key.
  hash_key = "LockId"

  attribute {
    name = "LockId"
    type = "S"
  }

  tags = {
    lab        = "50-remote-state-automation"
    managed_by = "terraform"
    owner      = "platform"
  }
}
