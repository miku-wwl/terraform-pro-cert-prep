run "provider_contract" {
  command = plan

  assert {
    condition     = output.provider_regions.primary == "us-east-1"
    error_message = "The primary module slot must use the us-east-1 provider."
  }

  assert {
    condition     = output.provider_regions.recovery == "us-west-2"
    error_message = "The recovery module slot must use the us-west-2 aliased provider."
  }

  assert {
    condition     = output.bucket_names.primary != output.bucket_names.recovery
    error_message = "Primary and recovery bucket names must be distinct."
  }

  assert {
    condition     = length(output.caller_accounts.primary) > 0 && length(output.caller_accounts.recovery) > 0
    error_message = "Both provider configurations must successfully call STS."
  }
}
