variable "service" {
  description = "Version 2 service contract with optional healthcheck metadata."
  type = object({
    name   = string
    port   = number
    tier   = string
    owners = list(string)
    healthcheck = optional(object({
      path             = string
      interval_seconds = number
    }))
  })

  validation {
    condition     = length(trimspace(var.service.name)) > 0
    error_message = "Service name must not be empty."
  }
}

variable "output_directory" {
  description = "Directory in which the managed manifest is written."
  type        = string
}

