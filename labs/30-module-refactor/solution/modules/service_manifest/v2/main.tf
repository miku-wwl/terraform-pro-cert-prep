resource "local_file" "this" {
  filename = "${var.output_directory}/${var.service.name}.manifest.json"
  content = jsonencode({
    name = var.service.name
    config = {
      port   = var.service.port
      tier   = var.service.tier
      owners = var.service.owners
    }
  })
}

