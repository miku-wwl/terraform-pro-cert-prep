data "aws_iam_policy_document" "assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "tfpro-capstone-${var.run_id}"
  description        = "Application role managed by the capstone app state."
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

resource "aws_iam_instance_profile" "this" {
  name = "tfpro-capstone-${var.run_id}"
  role = aws_iam_role.this.name
  tags = var.tags
}

resource "aws_s3_bucket" "manifest" {
  bucket        = "tfpro-capstone-${var.run_id}"
  force_destroy = true
  tags          = var.tags
}

resource "aws_s3_object" "manifest" {
  bucket       = aws_s3_bucket.manifest.id
  key          = "deployment/network.json"
  content_type = "application/json"
  content = jsonencode({
    vpc_id            = var.network_contract.vpc_id
    subnet_id         = var.network_contract.subnet_id
    security_group_id = var.network_contract.security_group_id
  })
  tags = var.tags

  lifecycle {
    precondition {
      condition     = alltrue([for value in values(var.network_contract) : length(value) > 0])
      error_message = "All network contract identifiers must be non-empty."
    }
  }
}
