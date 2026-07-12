output "service_file_ids" {
  description = "Baseline local_file IDs keyed by service name."
  value = {
    api    = local_file.api.id
    worker = local_file.worker.id
    ui     = local_file.ui.id
  }
}

output "service_ports" {
  description = "Service ports before the module refactor."
  value = {
    for name, service in var.services : name => service.port
  }
}

output "service_paths" {
  description = "Generated manifest filenames keyed by service name."
  value = {
    api    = local_file.api.filename
    worker = local_file.worker.filename
    ui     = local_file.ui.filename
  }
}

