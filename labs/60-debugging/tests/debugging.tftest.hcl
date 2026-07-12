run "repaired_contract_is_semantically_correct" {
  command = plan

  assert {
    condition     = join(",", output.enabled_service_names) == "api,worker"
    error_message = "Only the enabled api and worker services should be managed."
  }

  assert {
    condition     = join(",", output.service_owners) == "api-team,operations,platform"
    error_message = "Owners must be flattened, deduplicated, and sorted."
  }

  assert {
    condition     = output.manifest_payloads["api"].replicas == 2
    error_message = "The API manifest must use the typed replicas attribute."
  }

  assert {
    condition     = output.manifest_payloads["worker"].primary_owner == "operations"
    error_message = "The worker manifest must use the first owners entry."
  }

  assert {
    condition     = join(",", terraform_data.catalog.input.names) == "api,worker"
    error_message = "The catalog must reference the enabled service collection."
  }
}

