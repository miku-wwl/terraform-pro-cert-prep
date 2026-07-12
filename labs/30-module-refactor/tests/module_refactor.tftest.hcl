run "final_contract_is_stable" {
  command = plan

  assert {
    condition = output.service_ports == {
      api    = 8080
      ui     = 3000
      worker = 9090
    }
    error_message = "The module refactor changed a service port."
  }

  assert {
    condition     = alltrue([for version in values(output.module_contract_versions) : version == 2])
    error_message = "Every service must use module interface version 2."
  }

  assert {
    condition     = output.healthcheck_paths["api"] == "/healthz"
    error_message = "The v2 contract must expose the API healthcheck path."
  }

  assert {
    condition     = output.healthcheck_paths["ui"] == null && output.healthcheck_paths["worker"] == null
    error_message = "Optional healthchecks must remain null when omitted."
  }
}

