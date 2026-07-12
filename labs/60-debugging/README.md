# Lab 60 - Layered Terraform debugging

## Scenario

A failed service-manifest refactor has landed in your platform repository. The
configuration, provider selection, dependency lock data, and live state no
longer agree. One managed file was also deleted outside Terraform.

The starter is intentionally broken. Do not make it merely pass
`terraform validate`: recover the existing resources in the same state and
finish with a zero-change plan.

Timebox: 60 minutes. Runtime: local filesystem. Terraform: 1.6.6.

## Objectives

- classify errors as language, Terraform Core, provider, or state/drift faults
- repair a version constraint, provider source, alias, and stale lock data
- use `terraform state`, refresh-only planning, and a state-safe address move
- capture provider diagnostics with `TF_LOG` without committing the log
- prove that final resource IDs match the pre-failure baseline

This lab uses only the `hashicorp/local` provider and built-in
`terraform_data`; LocalStack is neither needed nor contacted.

## Setup

From the repository root:

```bash
bash scripts/lab.sh setup 60-debugging
cd .work/60-debugging
```

```powershell
pwsh ./scripts/lab.ps1 setup 60-debugging
Set-Location .work/60-debugging
```

Setup first applies the historical configuration, records its manifest IDs,
keeps that state, installs the broken starter, corrupts its working lock hash,
and deletes `generated/worker.json` out of band. A failing first command is
therefore expected.

## Debugging contract

Create `DEBUGGING_NOTES.md` in the work directory as your incident scratchpad.
For each checkpoint record the failing command, the first actionable error,
its layer, and the repair. The grader checks the infrastructure outcome; the
notes are for disciplined troubleshooting practice.

Do not delete `terraform.tfstate` or `.baseline-resource-fingerprint`. Do not
start in a fresh directory. Either action removes the state-recovery part of
the exercise.

## Checkpoint 1 - Terraform Core

Start at the earliest lifecycle stage instead of changing every suspicious
line at once:

```bash
terraform version
terraform init -input=false
```

Reconcile `required_version` with the repository pin (`1.6.6`). Classify this
as a Core compatibility failure, not a provider failure.

## Checkpoint 2 - Provider installation and selection

Inspect the provider requirements and the existing dependency selection:

```bash
terraform providers
terraform init -input=false
```

Repair and verify the provider source typo first. The setup also left a
deliberately invalid checksum in the *working* lock file. In this disposable
exercise, remove that known-corrupt working lock file and run `terraform init`
to select and verify the declared provider again; then keep the repaired
`.terraform.lock.hcl`. In a real incident, investigate an unexpected checksum
change and verify the package source before accepting a new lock selection.

Provider aliases are static references. Ensure the resource selects the alias
that is actually configured; an undeclared alias is not an endpoint or
authentication problem.

## Checkpoint 3 - Language and reference faults

Run formatting and validation separately:

```bash
terraform fmt -check -recursive
terraform validate
```

Follow each diagnostic to the variable type or declared symbol. Repair the
attribute-name and resource/local-reference faults inherited from the old
debugging challenge. Avoid weakening the input type to hide those mistakes.

## Checkpoint 4 - State addresses and real drift

Only after initialization and validation are clean, inspect the retained
state and refresh it:

```bash
terraform state list
terraform state show 'local_file.service["worker"]'
terraform plan -refresh-only
terraform plan
```

The historical address is `local_file.service`; the repaired configuration
uses `local_file.manifest`. Preserve every keyed instance with either a
declarative `moved` block or carefully quoted `terraform state mv` commands.
Do not use both for the same address.

The refresh-only plan should also expose the deleted worker file. A
refresh-only apply records observed drift but does not recreate the file; a
normal apply reconciles it. Finish by applying the repaired configuration.

## Checkpoint 5 - Provider trace

Capture one plan with provider tracing, then turn logging off. Logs may contain
paths and values, so keep the file in `.work` and remove it when done.

```bash
TF_LOG=TRACE TF_LOG_PATH=.terraform-debug.log terraform plan
grep -Ei 'provider|grpc' .terraform-debug.log | head
unset TF_LOG TF_LOG_PATH
```

```powershell
$env:TF_LOG = 'TRACE'
$env:TF_LOG_PATH = '.terraform-debug.log'
terraform plan
Select-String -Path .terraform-debug.log -Pattern 'provider|grpc' | Select-Object -First 10
Remove-Item Env:TF_LOG, Env:TF_LOG_PATH
```

Use the trace to identify plugin startup/RPC boundaries. The normal CLI
diagnostic remains the primary evidence for an HCL reference error.

## Acceptance criteria

- `terraform init -lockfile=readonly` and `terraform validate` succeed
- final state contains `local_file.manifest["api"]`,
  `local_file.manifest["worker"]`, and `terraform_data.catalog`
- no `local_file.service` address remains
- both manifest IDs equal the setup baseline IDs
- both generated JSON files exist with the expected payloads
- a normal plan reports zero add/change/destroy actions
- the Terraform contract tests pass

From the repository root, run:

```bash
bash scripts/lab.sh grade 60-debugging
```

```powershell
pwsh ./scripts/lab.ps1 grade 60-debugging
```

## Reset

```bash
bash scripts/lab.sh reset 60-debugging --force
```

```powershell
pwsh ./scripts/lab.ps1 reset 60-debugging -Force
```

Reset temporarily restores the valid configuration so that resources can be
destroyed even when the candidate is still broken, then removes only this
lab's `.work` directory.

## Official references

- [Debugging Terraform](https://developer.hashicorp.com/terraform/internals/debugging)
- [Dependency lock file](https://developer.hashicorp.com/terraform/language/files/dependency-lock)
- [State commands](https://developer.hashicorp.com/terraform/cli/commands/state)
- [`moved` blocks](https://developer.hashicorp.com/terraform/language/moved)
- [Refresh-only mode](https://developer.hashicorp.com/terraform/tutorials/state/refresh)
