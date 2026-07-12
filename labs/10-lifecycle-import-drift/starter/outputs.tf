output "managed_resource_ids" {
  description = "Identifiers used to confirm imports did not recreate resources."
  value = {
    bucket = aws_s3_bucket.legacy.id
    role   = aws_iam_role.publisher.id
  }
}

output "runbook_object" {
  description = "Object that must remain remotely after its state address is removed."
  value = {
    bucket = aws_s3_object.runbook.bucket
    key    = aws_s3_object.runbook.key
  }
}

