locals {
  network = data.terraform_remote_state.network.outputs.network_contract

  common_tags = {
    lab        = "50-remote-state-automation"
    managed_by = "terraform"
    owner      = "application"
    run        = var.lab_prefix
  }
}

resource "aws_security_group" "application" {
  name        = "${var.lab_prefix}-application"
  description = "Application-team security group"
  vpc_id      = local.network.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.lab_prefix}-application"
  })
}

resource "aws_security_group_rule" "from_base" {
  type                     = "ingress"
  description              = "Permit HTTPS from the network baseline group"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.application.id
  source_security_group_id = local.network.base_security_group_id
}
