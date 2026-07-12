# Lab 20 - Dynamic configuration, contracts, and sensitive state

## Scenario

A security platform exports network intents as CSV and service ownership as
JSON. Build a deterministic rule catalog, reject invalid inputs early, and add
runtime assertions without exposing a training token in normal CLI output.

This is a Terraform 1.6 lab. It uses only the built-in `terraform_data`
resource and dummy data.

## Objectives

- 2a: variable validation, preconditions, postconditions, checks, tests
- 2c: decode external files and transform collections
- 2d: stable `for_each` identities and lifecycle conditions
- 2e: typed inputs and complex outputs
- 2f: distinguish redaction from removal of sensitive values from state

Timebox: 45 minutes.

## Start

```powershell
pwsh ./scripts/lab.ps1 setup 20-dynamic-validation
Set-Location .work/20-dynamic-validation
```

The generated directory contains an incomplete but syntactically valid
starter. Do not edit canonical tests or fixtures.

## Tasks

1. Restrict `target_environment` to `dev`, `stage`, or `prod`.
2. Decode the CSV and JSON fixtures and convert ports/enabled flags to their
   real types.
3. Select only enabled rows in the target environment.
4. Key `terraform_data.rule` by a semantic key made from service, protocol,
   and port. CSV row position must not be part of the address.
5. Attach the owner from JSON and reject rules whose service has no owner.
6. Add lifecycle conditions that reject ports outside 1–65535 and malformed
   CIDRs.
7. Keep the provided top-level `check` block. Explain why a failed check is a
   warning and why hard constraints belong in validation or preconditions.
8. Preserve the dummy token demonstration. Mark sensitive output correctly
   and explain why `sensitive = true` does not remove a value from state.
9. Produce deterministic sorted outputs and pass all canonical tests.

## Required invariants

- Reordering the CSV does not change addresses.
- Disabled and other-environment rows are excluded.
- Unknown environments fail at variable validation.
- Invalid port/CIDR data fails before apply.
- No output prints the clear-text token in normal output.
- Only dummy training data may be used.

## Grade

```powershell
pwsh ./scripts/lab.ps1 grade 20-dynamic-validation
```

The starter is expected to fail behavioral tests. A completed candidate should
pass four test runs.

## Official references

- [Dynamic blocks](https://developer.hashicorp.com/terraform/language/expressions/dynamic-blocks)
- [Input variable validation](https://developer.hashicorp.com/terraform/language/values/variables#custom-validation-rules)
- [Custom conditions and checks](https://developer.hashicorp.com/terraform/language/expressions/custom-conditions)
- [Sensitive data in state](https://developer.hashicorp.com/terraform/language/state/sensitive-data)
- [Terraform tests](https://developer.hashicorp.com/terraform/language/tests)
