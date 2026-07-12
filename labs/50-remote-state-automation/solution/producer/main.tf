locals {
  common_tags = {
    lab        = "50-remote-state-automation"
    managed_by = "terraform"
    owner      = "network"
    run        = var.lab_prefix
  }
}

resource "aws_vpc" "network" {
  cidr_block           = "10.50.0.0/16"
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${var.lab_prefix}-vpc"
  })
}

resource "aws_subnet" "application" {
  vpc_id            = aws_vpc.network.id
  cidr_block        = "10.50.10.0/24"
  availability_zone = "${var.aws_region}a"

  tags = merge(local.common_tags, {
    Name = "${var.lab_prefix}-application"
  })
}

resource "aws_security_group" "base" {
  name        = "${var.lab_prefix}-base"
  description = "Network-team baseline security group"
  vpc_id      = aws_vpc.network.id

  tags = merge(local.common_tags, {
    Name = "${var.lab_prefix}-base"
  })
}
