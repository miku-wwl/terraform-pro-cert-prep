variable "name" {
  description = "Stable service name used for the manifest filename."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "Service name must not be empty."
  }
}

variable "config" {
  description = "Version 1 service configuration."
  type = object({
    port   = number
    tier   = string
    owners = list(string)
  })
}

variable "output_directory" {
  description = "Directory in which the managed manifest is written."
  type        = string
}

