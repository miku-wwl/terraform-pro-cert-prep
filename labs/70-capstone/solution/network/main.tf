data "aws_vpc" "central" {
  filter {
    name   = "tag:tfpro_run_id"
    values = [var.run_id]
  }

  filter {
    name   = "tag:tfpro_role"
    values = ["central"]
  }
}

data "aws_subnets" "central" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.central.id]
  }

  filter {
    name   = "tag:Name"
    values = ["tfpro-shared-${var.run_id}"]
  }

  filter {
    name   = "tag:tfpro_role"
    values = ["central"]
  }
}

data "aws_subnet" "central" {
  id = one(data.aws_subnets.central.ids)
}

locals {
  raw_rules = csvdecode(file(var.rules_file))

  rules = {
    for rule in local.raw_rules :
    rule.key => {
      protocol    = rule.protocol
      from_port   = tonumber(rule.from_port)
      to_port     = tonumber(rule.to_port)
      cidr        = rule.cidr
      description = rule.description
    }
    if tobool(rule.enabled)
  }
}

resource "aws_security_group" "application" {
  name        = "tfpro-capstone-${var.run_id}"
  description = "Application ingress managed by the capstone network state."
  vpc_id      = data.aws_vpc.central.id

  tags = {
    managed_by   = "terraform"
    lab          = "70-capstone"
    tfpro_run_id = var.run_id
  }

  lifecycle {
    precondition {
      condition     = data.aws_subnet.central.tags["tfpro_role"] == "central"
      error_message = "The selected subnet must be the central fixture, not the decoy."
    }
  }
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = local.rules

  security_group_id = aws_security_group.application.id
  ip_protocol       = each.value.protocol
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  cidr_ipv4         = each.value.cidr
  description       = each.value.description
}
