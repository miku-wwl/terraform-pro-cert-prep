# Lab 70 - Multi-state Platform Handoff Capstone

You are taking over a partially designed platform deployment. A fixture has
created a central VPC plus two deliberately same-named subnets. Your task is to
select the correct infrastructure, build deterministic network policy from a
CSV export, expose a small state contract, and deploy application support
resources through a reusable module.

This capstone runs against LocalStack with Terraform 1.6.6. Work only in the
generated `.work/70-capstone` directory. The repository copies a deliberately
incomplete starter there; `solution/` is a reference implementation, not part
of the candidate workspace.

## Timebox and scoring

Timebox: 90 minutes. Suggested score: 100 points.

| Checkpoint | Points |
|---|---:|
| Exact data-source selection | 15 |
| Typed CSV transformation and stable rule addresses | 20 |
| Network state and minimal outputs | 15 |
| Application module contract | 20 |
| Remote-state consumption and ownership boundary | 15 |
| Drift/reorder analysis, final plans, and cleanup | 15 |

## Setup

~~~bash
bash ./scripts/lab.sh setup 70-capstone
cd .work/70-capstone
~~~

Windows:

~~~powershell
pwsh ./scripts/lab.ps1 setup 70-capstone
Set-Location .work/70-capstone
~~~

Setup creates a fixture VPC and two subnets with the same `Name` tag. The
subnets differ by a `tfpro_role` tag. It then writes non-secret variables and
copies `rules.csv` into the candidate workspace.

## Checkpoint 1 - Select the fixture precisely

The starter network data source is intentionally under-constrained.

1. Select the VPC using the lab run ID.
2. Select the subnet using both the run ID and `tfpro_role = "central"`.
3. Do not use `one(data.aws_subnets...)` until filters guarantee exactly one
   result.
4. Add a precondition that documents the expected fixture ownership tag.

The decoy must never appear in a managed resource or output.

## Checkpoint 2 - Build deterministic network policy

Decode `rules.csv`, normalize string fields to their real types, discard rows
where `enabled` is false, and key the resulting map by the CSV `key` column.
Create one `aws_vpc_security_group_ingress_rule` per enabled row.

Required addresses include:

~~~text
aws_vpc_security_group_ingress_rule.this["https"]
aws_vpc_security_group_ingress_rule.this["metrics"]
~~~

Changing only CSV row order must not replace or rename resources.

## Checkpoint 3 - Publish a minimal network contract

Apply the `network` root. It owns only the security group and its ingress
rules. Its output contract must expose only:

- selected VPC ID;
- selected subnet ID;
- application security-group ID.

Do not expose the full resource object or credentials.

## Checkpoint 4 - Complete the application module

Complete `app/modules/application` so the root module delegates ownership of:

- an IAM role and instance profile;
- an S3 bucket;
- a JSON deployment-manifest object.

The child module declares provider requirements but contains no provider
configuration. Use typed inputs, useful descriptions, validation, and outputs.
The manifest must record only the three values from the network contract.

## Checkpoint 5 - Consume state without sharing ownership

The `app` root reads `../network/terraform.tfstate` through
`terraform_remote_state`, maps only the required outputs into the module, and
does not manage any network resource. Apply it only after the network root.

CLI workspaces are not a substitute for this ownership boundary. HCP Terraform
workspaces are a different remote execution and state construct.

## Checkpoint 6 - Prove stability and reconcile drift

1. Run zero-change plans in both roots.
2. Temporarily point `rules_file` to `rules-reordered.csv`; the network plan
   must still report zero changes.
3. Introduce an out-of-band tag change to the application bucket, compare a
   normal plan with `-refresh-only`, then reconcile to configuration.
4. Inspect both states and explain why no address is owned twice.

## Grade and reset

From the repository root:

~~~bash
bash ./scripts/lab.sh grade 70-capstone
bash ./scripts/lab.sh reset 70-capstone --force
~~~

The grader checks configuration, state addresses, remote resources, exact
fixture selection, CSV reorder stability, and zero-change plans. Reset destroys
application, network, and fixture resources in dependency order.

## Guardrails

- LocalStack only; do not point this lab at a real AWS endpoint.
- Never commit credentials, state, plan files, or `.terraform` directories.
- Do not destroy and recreate fixture resources to avoid the data-source task.
- Do not move network resources into application state.
- A refresh-only plan is analysis; only a corresponding apply updates state.

## Official references

- [Data sources](https://developer.hashicorp.com/terraform/language/data-sources)
- [`for_each`](https://developer.hashicorp.com/terraform/language/meta-arguments/for_each)
- [Module composition](https://developer.hashicorp.com/terraform/language/modules/develop/composition)
- [`terraform_remote_state`](https://developer.hashicorp.com/terraform/language/state/remote-state-data)
- [Custom conditions](https://developer.hashicorp.com/terraform/language/expressions/custom-conditions)
