variable "run_id" {
  description = "Unique resource suffix."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.run_id))
    error_message = "run_id may contain only letters, digits, and hyphens."
  }
}

variable "network_contract" {
  description = "Minimal values published by network state."
  type = object({
    vpc_id            = string
    subnet_id         = string
    security_group_id = string
  })
}

variable "tags" {
  description = "Tags common to application resources."
  type        = map(string)

  validation {
    condition     = alltrue([for key in ["managed_by", "lab", "tfpro_run_id"] : contains(keys(var.tags), key)])
    error_message = "tags must contain managed_by, lab, and tfpro_run_id."
  }
}
