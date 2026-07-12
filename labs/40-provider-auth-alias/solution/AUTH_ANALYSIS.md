# Authentication analysis — model answer

## LocalStack runner

- Credential source: process environment variables set by the runner.
- Mock credentials are still required because the AWS SDK credential chain signs
  requests even when the endpoint is LocalStack.
- Inline keys would enter source control, logs, plans, or copied workspaces and
  would couple a reusable configuration to one identity.

## Shared profile

- A named profile is reasonable for an interactive workstation when the
  organization manages the shared AWS config and credential files outside the
  repository.
- Select it with the process environment or a non-secret root provider setting;
  do not configure a profile in a reusable child module.
- Tokens, cached role credentials, SSO cache data, and source credentials stay
  outside version control.

## Assume role

- The root provider owns `assume_role`; a child module declares only its provider
  requirements and aliases.
- LocalStack can exercise configuration parsing and basic calls through the
  selected provider.
- Real AWS is required to prove caller permission, trust policy, external ID,
  session policy, permission boundary, and service authorization.

## Automation

- Prefer short-lived workload identity or a platform's dynamic provider
  credentials over long-lived static access keys.
- A committed `.tfvars` file is not a secret store and can propagate into plans,
  state, logs, caches, and review systems.

## Provider precedence

An explicit root provider configuration selects settings such as region, profile,
and role. Remaining authentication settings are resolved by the AWS SDK/provider
credential chain, including process environment and shared AWS files. Inspect the
provider graph with `terraform providers`, inspect non-secret process variable
names, and use `TF_LOG` only with care because debug logs can contain sensitive
request data. Never print the secret values while diagnosing the active source.
