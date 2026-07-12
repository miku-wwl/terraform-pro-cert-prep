locals {
  output_directory = path.root
}

module "service_manifests" {
  for_each = var.services
  source   = "./modules/service_manifest/v2"

  service = {
    name        = each.key
    port        = each.value.port
    tier        = each.value.tier
    owners      = each.value.owners
    healthcheck = each.value.healthcheck
  }

  output_directory = local.output_directory
}

moved {
  from = local_file.api
  to   = module.service_manifests["api"].local_file.this
}

moved {
  from = local_file.worker
  to   = module.service_manifests["worker"].local_file.this
}

moved {
  from = local_file.ui
  to   = module.service_manifests["ui"].local_file.this
}

