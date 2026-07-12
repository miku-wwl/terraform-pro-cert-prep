output "application" {
  description = "TODO: replace the placeholder module contract."
  value = {
    bucket = module.application.bucket_name
    role   = module.application.role_name
  }
}
