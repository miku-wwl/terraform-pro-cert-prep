output "manifest" {
  description = "Managed file and rendered service data."
  value = {
    id       = local_file.this.id
    filename = local_file.this.filename
    service = merge(var.config, {
      name = var.name
    })
  }
}

output "contract" {
  description = "Version 1 interface metadata."
  value = {
    interface_version = 1
  }
}

