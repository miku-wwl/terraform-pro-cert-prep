output "enabled_service_names" {
  value = sort(keys(local_file.manifests))
}

output "service_owners" {
  value = local.owner_index
}

output "manifest_ids" {
  value = {
    for name, manifest in local_file.manifests : name => manifest.id
  }
}

output "resource_fingerprint" {
  value = join(",", [
    for name in sort(keys(local_file.manifests)) : "${name}:${local_file.manifests[name].id}"
  ])
}

