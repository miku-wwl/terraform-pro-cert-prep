variable "services" {
  description = "Service definitions consumed by module interface v2."
  type = map(object({
    port   = number
    tier   = string
    owners = list(string)
    healthcheck = optional(object({
      path             = string
      interval_seconds = number
    }))
  }))

  default = {
    api = {
      port   = 8080
      tier   = "backend"
      owners = ["platform", "api-team"]
      healthcheck = {
        path             = "/healthz"
        interval_seconds = 30
      }
    }
    worker = {
      port   = 9090
      tier   = "backend"
      owners = ["platform", "operations"]
    }
    ui = {
      port   = 3000
      tier   = "frontend"
      owners = ["design-systems", "platform"]
    }
  }
}

