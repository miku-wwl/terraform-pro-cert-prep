data "terraform_remote_state" "network" {
  backend = "local"

  config = {
    path = "../network/terraform.tfstate"
  }
}

module "application" {
  source = "./modules/application"

  run_id = var.run_id
  network_contract = {
    vpc_id            = data.terraform_remote_state.network.outputs.vpc_id
    subnet_id         = data.terraform_remote_state.network.outputs.subnet_id
    security_group_id = data.terraform_remote_state.network.outputs.security_group_id
  }

  tags = {
    managed_by   = "terraform"
    lab          = "70-capstone"
    tfpro_run_id = var.run_id
  }
}
