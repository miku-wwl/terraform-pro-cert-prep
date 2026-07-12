output "backend" {
  description = "Identifiers needed to configure, but not authenticate, backend clients."
  value = {
    bucket     = aws_s3_bucket.state.id
    lock_table = aws_dynamodb_table.locks.name
  }
}
