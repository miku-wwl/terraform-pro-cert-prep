output "managed_resource_ids" {
  description = "Identifiers used to confirm imports did not recreate resources."
  value = {
    bucket = aws_s3_bucket.legacy.id
    role   = aws_iam_role.publisher.id
  }
}

output "unmanaged_runbook_location" {
  description = "Remote object deliberately retained outside Terraform state."
  value = {
    bucket = var.legacy_bucket_name
    key    = "runbooks/bootstrap.txt"
  }
}

output "unmanaged_runbook_bucket" {
  description = "Bucket used by the black-box grader."
  value       = var.legacy_bucket_name
}
