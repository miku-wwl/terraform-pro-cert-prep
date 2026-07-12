output "bucket_name" {
  description = "Bucket containing the deployment manifest."
  value       = aws_s3_bucket.manifest.id
}

output "manifest_key" {
  description = "Key of the deployment manifest."
  value       = aws_s3_object.manifest.key
}

output "role_name" {
  description = "Application instance role."
  value       = aws_iam_role.this.name
}
