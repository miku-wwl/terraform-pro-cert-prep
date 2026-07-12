# Lab 10 - Recover Ownership, Import Resources, and Reconcile Drift

You have inherited a deployment bucket and an IAM publishing role that exist in
AWS but are missing from Terraform state. A runbook object in the bucket must
remain available, but Terraform must stop managing it.

This lab runs against LocalStack and is designed for Terraform 1.6. Complete
all work in the generated working directory so every checkpoint uses the same
state.

## Exam objectives

- 1a: initialize a working directory
- 1b: generate normal and refresh-only plans
- 1c: apply configuration and refresh-only plans
- 1d: clean up managed resources
- 1e: import resources, inspect state, remove an address, and reconcile drift
- 2b: use provider data sources
- 2d: use resource lifecycle and meta-arguments

## Timebox

45 minutes.

## Setup

From the repository root:

~~~bash
bash ./scripts/lab.sh setup 10-lifecycle-import-drift
cd .work/10-lifecycle-import-drift
terraform init
~~~

On Windows:

~~~powershell
pwsh ./scripts/lab.ps1 setup 10-lifecycle-import-drift
Set-Location .work/10-lifecycle-import-drift
terraform init
~~~

The setup fixture creates:

- one S3 bucket with the required tags;
- one object at <code>runbooks/bootstrap.txt</code>;
- one IAM role with the expected trust policy, description, and tags.

The fixture writes their names into <code>lab.auto.tfvars.json</code>.

## Tasks

### Checkpoint 1 - Inspect the unmanaged resources

1. Review the starter configuration.
2. Run a plan and explain why Terraform proposes to create resources that
   already exist remotely.
3. Inspect the resources with <code>awslocal</code> or the AWS CLI configured
   for the LocalStack endpoint.

Do not apply the create plan.

### Checkpoint 2 - Import through both supported workflows

1. Create a Terraform 1.6 import block for
   <code>aws_s3_bucket.legacy</code>.
2. Import <code>aws_iam_role.publisher</code> with the CLI.
3. Import <code>aws_s3_object.runbook</code> with the CLI.
4. Use <code>terraform state list</code> and <code>terraform state show</code>
   to verify all three addresses.
5. Produce a plan with no resource changes.

Terraform 1.6 import blocks do not support <code>for_each</code>. Use one
static import block for this resource.

### Checkpoint 3 - Stop managing an object without deleting it

1. Remove <code>aws_s3_object.runbook</code> from state.
2. Remove its resource block from the configuration.
3. Verify the remote object still exists.
4. Verify the object address is absent from state.

Do not run destroy to accomplish this checkpoint.

### Checkpoint 4 - Detect and reconcile drift

From the repository root, run the drift fixture:

~~~bash
bash labs/10-lifecycle-import-drift/fixtures/drift.sh
~~~

or:

~~~powershell
pwsh labs/10-lifecycle-import-drift/fixtures/drift.ps1
~~~

Then:

1. Generate a normal plan and identify the remote changes.
2. Generate <code>terraform plan -refresh-only</code> and explain how it
   differs from the normal plan.
3. Reconcile the drift so the remote role and bucket again match the
   configuration.
4. Confirm a final normal plan exits with no changes.

A refresh-only plan does not update state by itself. Updating state requires a
corresponding refresh-only apply.

## Final invariants

- The bucket and role are managed at the expected addresses.
- Neither resource was recreated during import.
- The runbook object exists remotely but is absent from Terraform state.
- Bucket and role tags match the configuration.
- The role description matches the configuration.
- A normal plan reports zero changes.

## Grade and reset

~~~bash
bash ./scripts/lab.sh grade 10-lifecycle-import-drift
bash ./scripts/lab.sh reset 10-lifecycle-import-drift
~~~

Reset deletes the unmanaged runbook object before destroying the bucket. It
must not delete dependency lock files or affect another lab.

## Official references

- [Import configuration](https://developer.hashicorp.com/terraform/language/import)
- [`terraform import`](https://developer.hashicorp.com/terraform/cli/commands/import)
- [`terraform state rm`](https://developer.hashicorp.com/terraform/cli/commands/state/rm)
- [Refresh-only mode](https://developer.hashicorp.com/terraform/tutorials/state/refresh)
- [AWS import practice lab](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-import-block-AWS)
