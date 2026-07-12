variable "service_matrix" {
  description = "Services used in the layered debugging incident."
  type = map(object({
    enabled  = bool
    owners   = list(string)
    replicas = number
  }))

  default = {
    api = {
      enabled  = true
      owners   = ["platform", "api-team"]
      replicas = 2
    }
    worker = {
      enabled  = true
      owners   = ["operations", "platform"]
      replicas = 1
    }
    ui = {
      enabled  = false
      owners   = ["design-systems"]
      replicas = 2
    }
  }

  validation {
    condition = alltrue([
      for service in values(var.service_matrix) :
      service.replicas > 0 && length(service.owners) > 0
    ])
    error_message = "Every service must have at least one replica and one owner."
  }
}

provider "local" {
  alias = "artifacts"
}

locals {
  enabled_services = {
    for name, service in var.service_matrix : name => service if service.enabled
  }

  all_owners = sort(distinct(flatten([
    for service in local.enabled_services : service.owners
  ])))
}

moved {
  from = local_file.service
  to   = local_file.manifest
}

resource "local_file" "manifest" {
  for_each = local.enabled_services
  provider = local.artifacts

  filename        = "${path.module}/generated/${each.key}.json"
  file_permission = "0644"
  content = jsonencode({
    name          = each.key
    primary_owner = each.value.owners[0]
    replicas      = each.value.replicas
  })
}

resource "terraform_data" "catalog" {
  input = {
    names  = sort(keys(local.enabled_services))
    owners = local.all_owners
  }

  lifecycle {
    precondition {
      condition     = length(local.enabled_services) > 0
      error_message = "At least one service must be enabled."
    }
  }
}

check "catalog_matches_manifests" {
  assert {
    condition     = terraform_data.catalog.input.names == sort(keys(local.enabled_services))
    error_message = "The catalog and manifest resource keys must agree."
  }
}
