output "bucket_names" {
  description = "Bucket names managed through the two provider configurations."
  value       = module.storage_pair.bucket_names
}

output "provider_regions" {
  description = "Regions reported by the providers passed into the child module."
  value       = module.storage_pair.provider_regions
}

output "caller_accounts" {
  description = "Account IDs returned by STS through each provider configuration."
  value       = module.storage_pair.caller_accounts
}
