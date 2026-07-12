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

resource "local_file" "manifest" {
  for_each = local.enabled_services
  provider = local.manifests

  filename        = "${path.module}/generated/${each.key}.json"
  file_permission = "0644"
  content = jsonencode({
    name          = each.key
    replica_count = each.value.replica_count
    primary_owner = each.value.owner[0]
  })
}

resource "terraform_data" "catalog" {
  input = {
    names  = sort(keys(local.enabled_service))
    owners = local.owner_index
  }
}

