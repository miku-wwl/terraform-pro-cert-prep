run "prod_rules_are_filtered_typed_and_stable" {
  command = plan

  assert {
    condition     = join(",", output.rule_keys) == "api:tcp:443,worker:tcp:8443"
    error_message = "Expected stable keys for the two enabled prod rules."
  }

  assert {
    condition     = output.rule_profiles["api:tcp:443"].port == 443
    error_message = "CSV port values must be numbers."
  }

  assert {
    condition     = join(",", output.rules_by_owner["platform"]) == "api:tcp:443"
    error_message = "API rule must be grouped under platform."
  }
}

run "reordered_csv_preserves_rule_identity" {
  command = plan

  variables {
    rules_file = "fixtures/rules-reordered.csv"
  }

  assert {
    condition     = join(",", output.rule_keys) == "api:tcp:443,worker:tcp:8443"
    error_message = "CSV order must not change semantic resource keys."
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

run "invalid_rule_fails_resource_contract" {
  command = plan

  variables {
    rules_file = "fixtures/rules-invalid.csv"
  }

  expect_failures = [
    terraform_data.rule,
  ]
}
