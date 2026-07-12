# Authentication analysis

Complete this file before grading.

## LocalStack runner

- Credential source:
- Why credentials are still required for a mock endpoint:
- Why keys must not be written in `provider "aws"`:

## Shared profile

- Appropriate interactive use:
- Where the profile is selected:
- Secret material that must remain outside the repository:

## Assume role

- Which module owns the `assume_role` block:
- What LocalStack can validate:
- What requires a real AWS authorization test:

## Automation

- Preferred short-lived credential mechanism:
- Why a committed `.tfvars` file is inappropriate:

## Provider precedence

Describe how an explicit provider argument, environment variables, and shared AWS
configuration can interact. Record the commands you used to identify the active
provider configuration without printing a secret.
