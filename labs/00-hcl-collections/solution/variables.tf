variable "catalog_file" {
  description = "Path to the CMDB CSV, relative to this root module."
  type        = string
  default     = "fixtures/services.csv"
}

variable "target_environment" {
  description = "Environment whose enabled services should be managed."
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["dev", "stage", "prod"], var.target_environment)
    error_message = "target_environment must be one of: dev, stage, prod."
  }
}
