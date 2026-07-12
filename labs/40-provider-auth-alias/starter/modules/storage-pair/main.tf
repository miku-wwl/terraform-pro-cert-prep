data "aws_region" "primary" {
  provider = aws.primary
}

data "aws_region" "recovery" {
  provider = aws.recovery
}

data "aws_caller_identity" "primary" {
  provider = aws.primary
}

data "aws_caller_identity" "recovery" {
  provider = aws.recovery
}

resource "aws_s3_bucket" "primary" {
  provider = aws.primary
  bucket   = "${var.name_prefix}-primary"

  tags = merge(var.common_tags, {
    role            = "primary"
    provider_region = data.aws_region.primary.name
  })
}

resource "aws_s3_bucket" "recovery" {
  provider = aws.recovery
  bucket   = "${var.name_prefix}-recovery"

  tags = merge(var.common_tags, {
    role            = "recovery"
    provider_region = data.aws_region.recovery.name
  })
}
