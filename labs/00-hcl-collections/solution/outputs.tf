output "active_service_names" {
  description = "Enabled service names in deterministic order."
  value       = sort(keys(terraform_data.service))
}

output "managed_service_addresses" {
  description = "Complete resource addresses in deterministic order."
  value = [
    for key in sort(keys(terraform_data.service)) :
    "terraform_data.service[\"${key}\"]"
  ]
}

output "services_by_owner" {
  description = "Selected service names grouped by owner."
  value       = local.services_by_owner
}

output "service_profiles" {
  description = "Typed service profiles keyed by stable service name."
  value = {
    for key, service in terraform_data.service : key => service.input
  }
}
