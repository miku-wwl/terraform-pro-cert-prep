data "terraform_remote_state" "network" {
  backend = "local"

  config = {
    path = "../network/terraform.tfstate"
  }
}

module "application" {
  source = "./modules/application"

  run_id = var.run_id

  # TODO: map only the documented vpc_id, subnet_id, and security_group_id
  # outputs. Passing the entire output object couples both state owners.
  network_contract = data.terraform_remote_state.network.outputs

  tags = {
    managed_by   = "terraform"
    lab          = "70-capstone"
    tfpro_run_id = var.run_id
  }
}
