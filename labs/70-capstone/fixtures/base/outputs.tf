output "central_vpc_id" {
  value = aws_vpc.central.id
}

output "central_subnet_id" {
  value = aws_subnet.central.id
}

output "decoy_subnet_id" {
  value = aws_subnet.decoy.id
}
