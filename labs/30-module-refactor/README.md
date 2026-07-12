# Lab 30 - State-safe module refactor

## Scenario

Your platform team owns three service manifest files. The files are currently
managed by repeated resources in a root module. Refactor that monolith into a
reusable module without replacing a resource or changing a manifest ID.

This lab is deliberately stateful. A refactor performed against a fresh state
does not prove that you can preserve resource identity.

## Exam objectives

- 1e: manage state and resource addresses
- 2d/2e: use `for_each`, typed values, and outputs
- 4a/4b/4d: create, call, and refactor into a module
- 4c: evolve a module interface while preserving managed objects

Timebox: 60 minutes. Runtime: local filesystem only. Terraform: 1.6.6.

## Setup: apply the monolith first

Use the setup script. It copies `starter/` to the lab work directory, applies
the monolith, and records the three baseline resource IDs.

```bash
bash labs/30-module-refactor/scripts/bootstrap.sh
cd .work/30-module-refactor
```

```powershell
pwsh labs/30-module-refactor/scripts/bootstrap.ps1
Set-Location .work/30-module-refactor
```

Do not delete `terraform.tfstate`, `.baseline-service-file-ids.json`, or start
the refactor in another directory. All checkpoints use this same state.

## Checkpoint 1: establish the baseline

Confirm that the state has these addresses and record the IDs yourself:

```bash
terraform state list
terraform output -json service_file_ids
```

Expected root resource addresses:

```text
local_file.api
local_file.ui
local_file.worker
```

## Checkpoint 2: refactor to module interface v1

Create a child module named `service_manifest` with an explicit v1 contract:

- `name`: non-empty string
- `config`: object containing `port`, `tier`, and `owners`
- `output_directory`: string
- output `manifest`: ID, filename, and rendered service data
- `required_version = "~> 1.6.0"`
- an explicit `hashicorp/local` provider requirement

Call one module instance per service with `for_each`. The module resource must
remain `local_file.this`.

Add three declarative `moved` blocks from the root resources to the module
instances. Before applying, the plan must report:

```text
Plan: 0 to add, 0 to change, 0 to destroy.
```

The reference implementation of this intermediate contract is under
`solution/modules/service_manifest/v1` and `solution/checkpoints/v1-root`.
Do not copy it until you have attempted the checkpoint.

### Declarative versus imperative moves

Use `moved` blocks for the graded solution because they document the migration
for every caller. Also rehearse the equivalent command syntax on paper:

```text
terraform state mv 'local_file.api' 'module.service_manifests["api"].local_file.this'
```

Do not run both mechanisms against the same address. `terraform state mv` is
useful for one-off operational repair; a committed `moved` block is the
repeatable module-refactor record.

## Checkpoint 3: evolve the interface to v2

Upgrade the module source to a v2 interface that accepts one `service` object:

- required: `name`, `port`, `tier`, and `owners`
- optional: `healthcheck` with `path` and `interval_seconds`
- output `contract` reports `interface_version = 2`

The v2 module must keep the resource address `local_file.this`, filename, and
rendered file content compatible with v1. Re-run `terraform init` after changing
the local module source. Apply any output-only interface change, then require a
second plan with zero resource changes.

This is a Terraform 1.6-compatible interface evolution exercise. Local module
sources do not accept a `version` argument; registry module sources do. The
versioned local directories make the interface transition repeatable without a
registry dependency.

## Acceptance criteria

- the final state contains only the three module resource addresses
- no old root resource address remains
- all three final IDs exactly match the recorded baseline IDs
- every module reports interface version 2
- a final plan has zero add/change/destroy actions
- both service data and generated filenames are unchanged

Run the grader:

```bash
bash ../../labs/30-module-refactor/scripts/validate.sh "$(pwd)"
```

```powershell
pwsh ../../labs/30-module-refactor/scripts/validate.ps1 -WorkDir (Get-Location)
```

## Cleanup

From the repository root:

```bash
bash labs/30-module-refactor/scripts/reset.sh
```

```powershell
pwsh labs/30-module-refactor/scripts/reset.ps1
```

## Official references

- [Module development](https://developer.hashicorp.com/terraform/language/modules/develop)
- [Module syntax](https://developer.hashicorp.com/terraform/language/modules/syntax)
- [`moved` blocks](https://developer.hashicorp.com/terraform/language/moved)
- [Move resources in state](https://developer.hashicorp.com/terraform/cli/commands/state/mv)
- [Provider requirements in modules](https://developer.hashicorp.com/terraform/language/modules/develop/providers)
