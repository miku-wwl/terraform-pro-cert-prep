locals {
  catalog_rows = csvdecode(file("${path.module}/${var.catalog_file}"))

  normalized_services = [
    for row in local.catalog_rows : {
      name        = trimspace(row.service)
      owner       = trimspace(row.owner)
      environment = trimspace(row.environment)
      port        = tonumber(row.port)
      enabled     = tobool(row.enabled)
      tier        = trimspace(row.tier)
    }
  ]

  # TODO: Select only enabled services in the target environment and replace the
  # row-number identity with a stable service-name identity.
  selected_services = {
    for index, service in local.normalized_services :
    tostring(index) => service
    if service.environment == var.target_environment
  }

  # TODO: Make both the outer grouping and every owner's service list
  # deterministic. The current expression also includes disabled records.
  services_by_owner = {
    for owner in distinct([for service in local.normalized_services : service.owner]) :
    owner => [
      for service in local.normalized_services : service.name
      if service.owner == owner
    ]
  }
}

resource "terraform_data" "service" {
  for_each = local.selected_services

  input = {
    name        = each.value.name
    owner       = each.value.owner
    environment = each.value.environment
    port        = each.value.port
    tier        = each.value.tier
  }
}
