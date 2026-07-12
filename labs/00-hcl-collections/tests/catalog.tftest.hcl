run "default_catalog_is_typed_filtered_and_sorted" {
  command = plan

  assert {
    condition     = join(",", output.active_service_names) == "api,metrics,worker"
    error_message = "Expected enabled prod services sorted as api, metrics, worker."
  }

  assert {
    condition = join(",", output.managed_service_addresses) == join(",", [
      "terraform_data.service[\"api\"]",
      "terraform_data.service[\"metrics\"]",
      "terraform_data.service[\"worker\"]",
    ])
    error_message = "Resource addresses must use stable service-name keys in sorted order."
  }

  assert {
    condition     = output.service_profiles["api"].port == 443 && output.service_profiles["api"].tier == "critical"
    error_message = "CSV values must be normalized into typed service profiles."
  }

  assert {
    condition = (
      join(",", output.services_by_owner["platform"]) == "api" &&
      join(",", output.services_by_owner["data"]) == "worker" &&
      join(",", output.services_by_owner["observability"]) == "metrics"
    )
    error_message = "Only selected services should be grouped by owner."
  }
}

run "reordered_catalog_preserves_identity" {
  command = plan

  variables {
    catalog_file = "fixtures/services-reordered.csv"
  }

  assert {
    condition     = join(",", output.active_service_names) == "api,metrics,worker"
    error_message = "CSV row ordering must not affect sorted service output."
  }

  assert {
    condition = join(",", output.managed_service_addresses) == join(",", [
      "terraform_data.service[\"api\"]",
      "terraform_data.service[\"metrics\"]",
      "terraform_data.service[\"worker\"]",
    ])
    error_message = "CSV row ordering must not affect for_each resource identity."
  }
}

run "unknown_environment_is_rejected" {
  command = plan

  variables {
    target_environment = "qa"
  }

  expect_failures = [
    var.target_environment,
  ]
}
