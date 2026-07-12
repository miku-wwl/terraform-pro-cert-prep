output "application" {
  description = "Application resources and the network IDs recorded in its manifest."
  value = {
    bucket       = module.application.bucket_name
    manifest_key = module.application.manifest_key
    role         = module.application.role_name
  }
}
