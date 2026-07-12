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
    # TODO: accept only dev, stage, or prod.
    condition     = length(trimspace(var.target_environment)) > 0
    error_message = "target_environment must not be empty."
  }
}

variable "training_token" {
  description = "Dummy value used only to demonstrate sensitive state behavior."
  type        = string
  sensitive   = true
  default     = "dummy-token-for-training"
}
