locals {
  raw_rules = csvdecode(file("${path.module}/${var.rules_file}"))
  owners    = jsondecode(file("${path.module}/${var.owners_file}"))

  normalized_rules = [
    for row in local.raw_rules : {
      service     = trimspace(row.service)
      environment = trimspace(row.environment)
      protocol    = lower(trimspace(row.protocol))
      port        = tonumber(row.port)
      cidr        = trimspace(row.cidr)
      enabled     = tobool(row.enabled)
    }
  ]

  # TODO: filter by enabled + target environment and replace the positional key.
  selected_rules = {
    for index, rule in local.normalized_rules :
    tostring(index) => merge(rule, {
      owner = lookup(local.owners, rule.service, "unknown")
    })
    if rule.environment == var.target_environment
  }
}

check "all_selected_services_have_owners" {
  assert {
    condition     = alltrue([for rule in values(local.selected_rules) : rule.owner != "unknown"])
    error_message = "Every selected service must have an owner in owners.json."
  }
}

resource "terraform_data" "rule" {
  for_each = local.selected_rules
  input    = each.value

  lifecycle {
    precondition {
      # TODO: also enforce the maximum valid TCP/UDP port.
      condition     = each.value.port > 0
      error_message = "Rule ports must be between 1 and 65535."
    }

    postcondition {
      # TODO: use can(cidrnetmask(...)) to validate the rendered CIDR.
      condition     = length(self.output.cidr) > 0
      error_message = "Each rendered rule must contain a valid CIDR."
    }
  }
}

resource "terraform_data" "sensitive_demo" {
  input = {
    token = var.training_token
    note  = "Sensitive flags redact display but do not remove values from state."
  }
}

