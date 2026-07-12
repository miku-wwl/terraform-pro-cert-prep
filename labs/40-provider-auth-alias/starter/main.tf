module "storage_pair" {
  source = "./modules/storage-pair"

  name_prefix = var.name_prefix
  common_tags = var.common_tags

  providers = {
    aws.primary  = aws
    aws.recovery = aws # TODO: map the recovery slot to the aliased root provider.
  }
}

check "requested_regions_are_distinct" {
  assert {
    condition     = var.primary_region != var.recovery_region
    error_message = "Primary and recovery regions must differ."
  }
}

check "provider_regions_are_distinct" {
  assert {
    condition     = module.storage_pair.provider_regions.primary != module.storage_pair.provider_regions.recovery
    error_message = "Primary and recovery module slots must use different provider regions."
  }
}
