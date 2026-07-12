output "resource_fingerprint" {
  value = join(",", [
    for name in sort(keys(local_file.service)) : "${name}:${local_file.service[name].id}"
  ])
}

