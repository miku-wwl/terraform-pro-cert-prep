import {
  to = aws_s3_bucket.legacy
  id = var.legacy_bucket_name
}

# The IAM role is intentionally not represented by an import block. The lab
# requires importing it with the CLI before applying the final configuration.

