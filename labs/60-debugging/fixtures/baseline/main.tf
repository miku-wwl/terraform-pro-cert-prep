variable "service_matrix" {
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

resource "local_file" "service" {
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
}

