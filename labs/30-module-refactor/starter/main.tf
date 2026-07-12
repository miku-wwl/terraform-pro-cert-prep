locals {
  output_directory = path.root
}

resource "local_file" "api" {
  filename = "${local.output_directory}/api.manifest.json"
  content = jsonencode({
    name   = "api"
    config = var.services["api"]
  })
}

resource "local_file" "worker" {
  filename = "${local.output_directory}/worker.manifest.json"
  content = jsonencode({
    name   = "worker"
    config = var.services["worker"]
  })
}

resource "local_file" "ui" {
  filename = "${local.output_directory}/ui.manifest.json"
  content = jsonencode({
    name   = "ui"
    config = var.services["ui"]
  })
}

