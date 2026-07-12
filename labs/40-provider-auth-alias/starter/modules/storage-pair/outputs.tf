output "bucket_names" {
  description = "Names of the primary and recovery buckets."
  value = {
    primary  = "${var.name_prefix}-primary"
    recovery = "${var.name_prefix}-recovery"
  }
}

output "provider_regions" {
  description = "Regions reported by the provider configurations."
  value = {
    primary  = data.aws_region.primary.name
    recovery = data.aws_region.recovery.name
  }
}

output "caller_accounts" {
  description = "Account IDs returned by STS through each provider configuration."
  value = {
    primary  = data.aws_caller_identity.primary.account_id
    recovery = data.aws_caller_identity.recovery.account_id
  }
}
