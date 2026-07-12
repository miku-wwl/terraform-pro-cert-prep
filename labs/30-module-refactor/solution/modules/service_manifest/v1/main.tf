resource "local_file" "this" {
  filename = "${var.output_directory}/${var.name}.manifest.json"
  content = jsonencode({
    name   = var.name
    config = var.config
  })
}

