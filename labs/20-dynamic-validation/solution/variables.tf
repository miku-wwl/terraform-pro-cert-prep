variable "rules_file" {
  description = "CSV rule source relative to this root module."
  type        = string
  default     = "fixtures/rules.csv"
}

variable "owners_file" {
  description = "JSON owner source relative to this root module."
  type        = string
  default     = "fixtures/owners.json"
}

variable "target_environment" {
  description = "Environment selected from the rule catalog."
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["dev", "stage", "prod"], var.target_environment)
    error_message = "target_environment must be one of: dev, stage, prod."
  }
}

variable "training_token" {
  description = "Dummy value used only to demonstrate sensitive state behavior."
  type        = string
  sensitive   = true
  default     = "dummy-token-for-training"

  validation {
    condition     = length(var.training_token) >= 12
    error_message = "training_token must contain at least 12 characters."
  }
}
