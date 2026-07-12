# Lab 50 - Remote State, Locking, and Automation

The network and application teams are separating state ownership. You will
bootstrap an S3 backend and DynamoDB lock table, migrate an already-applied
network state, consume a deliberately small output contract, and construct a
saved-plan workflow that is safe to run without a terminal.

This lab targets Terraform 1.6.6. It intentionally uses DynamoDB state locking;
`use_lockfile` belongs to newer Terraform releases and is not the answer here.

## Objectives and timebox

This 90-minute lab covers initialization and migration options, saved plans,
state operations, provider locking, remote-state data sharing, and automation
exit codes. It maps primarily to objectives 1a-1e and 3a-3d.

## Setup

From the repository root:

~~~bash
bash ./scripts/lab.sh setup 50-remote-state-automation
cd .work/50-remote-state-automation
~~~

On Windows:

~~~powershell
pwsh ./scripts/lab.ps1 setup 50-remote-state-automation
Set-Location .work/50-remote-state-automation
~~~

Setup only creates a starter workspace and unique configuration files. It does
not create backend infrastructure or apply a Terraform configuration. Mock AWS
credentials are supplied by the runner environment, never by backend files.

The workspace contains three independent roots:

- `backend-bootstrap` owns the S3 bucket and DynamoDB table in local state;
- `producer` owns a VPC, subnet, and base security group;
- `consumer` reads the producer contract and owns a separate application
  security group.

Generated `backend-producer.hcl` and `backend-consumer.hcl` files are partial
backend configurations. They contain endpoints and identifiers, but no access
keys or secret keys.

## Checkpoint 1 - Bootstrap without a circular dependency

Complete `backend-bootstrap/main.tf`. The lock table partition key must be the
case-sensitive string `LockID` with DynamoDB type `S`.

~~~bash
terraform -chdir=backend-bootstrap init -input=false
terraform -chdir=backend-bootstrap apply -input=false -auto-approve
~~~

Keep this root on local state. A backend cannot safely manage the bucket and
table on which its own state depends. Confirm that bucket versioning is enabled
and inspect the generated partial backend files before continuing.

## Checkpoint 2 - Apply locally, then migrate

Initialize and apply the producer before enabling its backend block:

~~~bash
terraform -chdir=producer init -input=false
terraform -chdir=producer apply -input=false -auto-approve
terraform -chdir=producer state list
~~~

Activate an empty `backend "s3" {}` block in `producer/backend.tf`, then migrate
the existing state. Backend blocks cannot use input variables or locals.

~~~bash
terraform -chdir=producer init -migrate-state -force-copy \
  -backend-config=../backend-producer.hcl -input=false
terraform -chdir=producer state list
~~~

Inspect the S3 object and verify that the resource addresses did not change.
Use `-reconfigure` when selecting new backend settings without copying from the
previous backend; use `-migrate-state` when existing state must be copied.

## Checkpoint 3 - Consume a minimal state contract

Complete `consumer/data.tf` so `terraform_remote_state` reads the producer key,
then create only consumer-owned objects. Do not recreate or manage the
producer's VPC, subnet, or base security group in this root.

~~~bash
terraform -chdir=consumer init -reconfigure \
  -backend-config=../backend-consumer.hcl -input=false
terraform -chdir=consumer plan -out=consumer.tfplan -input=false
terraform -chdir=consumer apply -input=false consumer.tfplan
~~~

Remote-state consumers can read every root output in the state snapshot.
Marking an output sensitive only affects display; it is not an access-control
boundary. Export only the identifiers that form the intended contract.

## Checkpoint 4 - Observe lock contention

The grader safely inserts a temporary lock row and verifies that a producer
plan cannot acquire the same lock. Before grading, practice with two terminals:
hold a state-changing command in one terminal, then run this in the other:

~~~bash
terraform -chdir=producer plan -lock-timeout=0s -input=false
~~~

Read the lock ID and operation from the error. Do not use `force-unlock` while a
real operation is still active. Terraform 1.6 stores the S3 backend lock in the
DynamoDB table named by `dynamodb_table`.

## Checkpoint 5 - Automation contract

Complete both scripts under `automation/`. The workflow must:

1. initialize with `-reconfigure` and a partial backend file;
2. run `plan -detailed-exitcode -out=... -input=false`;
3. preserve exit code 0 (no changes) versus 2 (changes);
4. render the saved plan with `terraform show -json`;
5. apply exactly the saved plan only after the explicit value
   `TFPRO_APPROVE=apply` is present.

Run a plan-only pass with the script for your shell. For example:

~~~bash
bash automation/plan-apply.sh consumer
~~~

Do not place `-auto-approve` on an unsaved speculative plan in CI.

## Grade and reset

~~~bash
bash ./scripts/lab.sh grade 50-remote-state-automation
bash ./scripts/lab.sh reset 50-remote-state-automation --force
~~~

On PowerShell use `pwsh ./scripts/lab.ps1 ... -Force`. Grading verifies both
remote keys, ownership boundaries, a zero-change plan, JSON plan output, and
real DynamoDB lock contention. Reset deliberately destroys consumer, then
producer, and finally the locally managed backend bootstrap resources.

## Final invariants

- Bootstrap state remains local and owns only the backend bucket/table.
- Producer and consumer state use different S3 keys.
- Producer exports one minimal object-valued contract.
- Consumer state contains no producer-owned address.
- Normal plans for both remote roots have zero changes.
- No credentials appear in `.tf`, `.hcl`, state configuration, or artifacts.
- Teardown order is consumer, producer, backend bootstrap.

## Official references

- [Terraform 1.6.6 S3 backend documentation source](https://github.com/hashicorp/terraform/blob/v1.6.6/website/docs/language/settings/backends/s3.mdx)
- [`terraform init`](https://developer.hashicorp.com/terraform/cli/commands/init)
- [`terraform_remote_state`](https://developer.hashicorp.com/terraform/language/state/remote-state-data)
- [Automate Terraform](https://developer.hashicorp.com/terraform/tutorials/automation/automate-terraform)
- [JSON output format](https://developer.hashicorp.com/terraform/internals/json-format)
