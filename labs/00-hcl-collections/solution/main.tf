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

  selected_services = {
    for service in local.normalized_services :
    service.name => service
    if service.environment == var.target_environment && service.enabled
  }

  services_by_owner_grouped = {
    for name, service in local.selected_services : service.owner => name...
  }

  services_by_owner = {
    for owner, names in local.services_by_owner_grouped :
    owner => sort(names)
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
