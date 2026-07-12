locals {
  common_tags = {
    managed_by   = "tfpro-fixture"
    lab          = "70-capstone"
    tfpro_run_id = var.run_id
  }
}

resource "aws_vpc" "central" {
  cidr_block           = "10.70.0.0/16"
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name       = "tfpro-central-${var.run_id}"
    tfpro_role = "central"
  })
}

resource "aws_subnet" "central" {
  vpc_id            = aws_vpc.central.id
  cidr_block        = "10.70.1.0/24"
  availability_zone = "us-east-1a"

  tags = merge(local.common_tags, {
    Name       = "tfpro-shared-${var.run_id}"
    tfpro_role = "central"
  })
}

resource "aws_subnet" "decoy" {
  vpc_id            = aws_vpc.central.id
  cidr_block        = "10.70.2.0/24"
  availability_zone = "us-east-1b"

  tags = merge(local.common_tags, {
    Name       = "tfpro-shared-${var.run_id}"
    tfpro_role = "decoy"
  })
}
