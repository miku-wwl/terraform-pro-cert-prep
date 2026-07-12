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
    # TODO: Reject values other than dev, stage, and prod.
    condition     = length(trimspace(var.target_environment)) > 0
    error_message = "target_environment must not be empty."
  }
}
