output "application_contract" {
  description = "Consumer-owned identifiers plus the subnet selected from the producer contract."
  value = {
    security_group_id = aws_security_group.application.id
    subnet_id         = local.network.application_subnet_id
  }
}
