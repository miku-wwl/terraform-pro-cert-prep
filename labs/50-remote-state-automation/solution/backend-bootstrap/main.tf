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
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    lab        = "50-remote-state-automation"
    managed_by = "terraform"
    owner      = "platform"
  }
}
