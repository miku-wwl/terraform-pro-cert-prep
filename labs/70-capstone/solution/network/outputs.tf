output "vpc_id" {
  description = "Exact fixture VPC consumed by the application team."
  value       = data.aws_vpc.central.id
}

output "subnet_id" {
  description = "Central subnet selected despite a same-named decoy."
  value       = data.aws_subnet.central.id
}

output "security_group_id" {
  description = "Security group owned by the network state."
  value       = aws_security_group.application.id
}
