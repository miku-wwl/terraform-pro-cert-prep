output "manifest" {
  description = "Managed file and rendered service data."
  value = {
    id       = local_file.this.id
    filename = local_file.this.filename
    service  = var.service
  }
}

output "contract" {
  description = "Version 2 interface metadata."
  value = {
    interface_version = 2
    healthcheck       = var.service.healthcheck
  }
}

