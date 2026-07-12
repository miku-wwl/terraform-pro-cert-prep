output "enabled_service_names" {
  value = sort(keys(local_file.manifest))
}

output "service_owners" {
  value = local.all_owners
}

output "manifest_payloads" {
  value = {
    for name, service in local.enabled_services : name => {
      name          = name
      primary_owner = service.owners[0]
      replicas      = service.replicas
    }
  }
}

output "manifest_ids" {
  value = {
    for name, manifest in local_file.manifest : name => manifest.id
  }
}

output "resource_fingerprint" {
  value = join(",", [
    for name in sort(keys(local_file.manifest)) : "${name}:${local_file.manifest[name].id}"
  ])
}

