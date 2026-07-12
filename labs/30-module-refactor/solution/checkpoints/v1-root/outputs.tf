output "service_file_ids" {
  description = "Stable IDs after the v1 module refactor."
  value = {
    for name, manifest in module.service_manifests : name => manifest.manifest.id
  }
}

output "module_contract_versions" {
  description = "Version reported by every v1 module instance."
  value = {
    for name, manifest in module.service_manifests : name => manifest.contract.interface_version
  }
}

