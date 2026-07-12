output "network_contract" {
  description = "Small, versionable contract intentionally exposed to application roots."
  value = {
    vpc_id                 = aws_vpc.network.id
    application_subnet_id  = aws_subnet.application.id
    base_security_group_id = aws_security_group.base.id
  }
}
