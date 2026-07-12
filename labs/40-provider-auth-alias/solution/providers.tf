provider "aws" {
  region = var.primary_region

  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true

  endpoints {
    s3  = var.localstack_endpoint
    sts = var.localstack_endpoint
  }

  default_tags {
    tags = var.common_tags
  }
}

provider "aws" {
  alias  = "recovery"
  region = var.recovery_region

  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true

  endpoints {
    s3  = var.recovery_provider_endpoint
    sts = var.recovery_provider_endpoint
  }

  default_tags {
    tags = var.common_tags
  }
}
