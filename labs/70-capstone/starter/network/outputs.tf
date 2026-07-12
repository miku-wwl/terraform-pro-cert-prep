output "vpc_id" {
  value = data.aws_vpc.central.id
}

# TODO: publish only subnet_id and security_group_id, not a full provider
# object. The application state needs a deliberately small contract.
output "selected_subnet" {
  value = data.aws_subnet.selected
}

output "security_group_id" {
  value = aws_security_group.application.id
}
