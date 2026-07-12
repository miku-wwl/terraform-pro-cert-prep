data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket         = var.backend_bucket_name
    key            = var.producer_state_key
    region         = var.aws_region
    dynamodb_table = var.lock_table_name

    endpoints = {
      s3       = var.localstack_endpoint
      dynamodb = var.localstack_endpoint
    }
    use_path_style = true

    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
  }
}
