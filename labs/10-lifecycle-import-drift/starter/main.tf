locals {
  required_tags = {
    managed_by = "terraform"
    owner      = "platform"
    lab        = "10-lifecycle-import-drift"
  }
}

data "aws_iam_policy_document" "publisher_assume" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_s3_bucket" "legacy" {
  bucket = var.legacy_bucket_name
  tags   = local.required_tags
}

resource "aws_iam_role" "publisher" {
  name               = var.legacy_role_name
  description        = "Publishes legacy deployment metadata."
  assume_role_policy = data.aws_iam_policy_document.publisher_assume.json
  tags               = local.required_tags
}

resource "aws_s3_object" "runbook" {
  bucket       = aws_s3_bucket.legacy.id
  key          = "runbooks/bootstrap.txt"
  content      = "Keep this runbook available after Terraform stops managing it."
  content_type = "text/plain"
}

