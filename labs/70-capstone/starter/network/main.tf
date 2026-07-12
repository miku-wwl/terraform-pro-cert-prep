data "aws_vpc" "central" {
  filter {
    name   = "tag:tfpro_run_id"
    values = [var.run_id]
  }
}

# TODO: this query returns the central and decoy subnets. Constrain it by the
# ownership tag before using one(...).
data "aws_subnets" "candidate" {
  filter {
    name   = "tag:Name"
    values = ["tfpro-shared-${var.run_id}"]
  }
}

data "aws_subnet" "selected" {
  id = one(data.aws_subnets.candidate.ids)
}

locals {
  raw_rules = csvdecode(file(var.rules_file))

  # TODO: use a semantic key, convert strings to bool/number, and discard
  # disabled rows. Positional keys make addresses depend on CSV order.
  rules = {
    for index, rule in local.raw_rules :
    format("%03d", index) => rule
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
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = local.rules

  security_group_id = aws_security_group.application.id
  ip_protocol       = each.value.protocol
  from_port         = tonumber(each.value.from_port)
  to_port           = tonumber(each.value.to_port)
  cidr_ipv4         = each.value.cidr
  description       = each.value.description
}
