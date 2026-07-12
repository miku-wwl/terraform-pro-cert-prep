output "rule_keys" {
  description = "Stable semantic keys in deterministic order."
  value       = keys(terraform_data.rule)
}

output "rules_by_owner" {
  description = "Selected rule keys grouped by owner."
  value = {
    for owner in distinct([for rule in values(local.selected_rules) : rule.owner]) :
    owner => [
      for key, rule in local.selected_rules : key
      if rule.owner == owner
    ]
  }
}

output "rule_profiles" {
  description = "Typed rule profiles keyed by semantic identity."
  value       = local.selected_rules
}

output "training_token_demo" {
  description = "Sensitive dummy output; the value is still represented in state."
  value       = terraform_data.sensitive_demo.output
  sensitive   = true
}
