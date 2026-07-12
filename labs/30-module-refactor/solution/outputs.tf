output "service_file_ids" {
  description = "Stable local_file IDs keyed by service name."
  value = {
    for name, manifest in module.service_manifests : name => manifest.manifest.id
  }
}

output "service_ports" {
  description = "Service ports exposed through the v2 module contract."
  value = {
    for name, manifest in module.service_manifests : name => manifest.manifest.service.port
  }
}

output "service_paths" {
  description = "Generated manifest filenames keyed by service name."
  value = {
    for name, manifest in module.service_manifests : name => manifest.manifest.filename
  }
}

output "module_contract_versions" {
  description = "Interface version reported by each module instance."
  value = {
    for name, manifest in module.service_manifests : name => manifest.contract.interface_version
  }
}

output "healthcheck_paths" {
  description = "Optional healthcheck path exposed by interface v2."
  value = {
    for name, manifest in module.service_manifests : name => try(manifest.contract.healthcheck.path, null)
  }
}

