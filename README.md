# Terraform Authoring & Operations Professional Labs

This repository is an exam-oriented, local-first practice environment for the
Terraform Authoring and Operations Professional certification. It targets
Terraform **1.6.6**, uses LocalStack for AWS workflows, and grades observable
configuration, plan, state, and remote-resource invariants.

It is not an exam dump and does not reproduce the official exam. HashiCorp does
not publish a domain weighting, passing score, fixed lab count, or exact AWS
provider version. Repository scores and timeboxes are study aids only.

## Starter-state contract

The committed repository is always a clean starter:

- `starter/` contains deliberate TODOs, defects, or incomplete checkpoints;
- `solution/` is one reference implementation and is never copied by setup;
- canonical tests and grader details remain outside the candidate workspace;
- `setup` creates an isolated `.work/<lab-id>` directory;
- state, plans, logs, generated backend files, and `.terraform/` stay in
  `.work` and are ignored;
- dependency lock files are committed because they are source-controlled
  provider selections, not runtime state.

Do not edit a lab in place. Work only in the generated `.work` directory.

## Toolchain

Required:

- Terraform 1.6.x; repository pin: 1.6.6
- PowerShell 7 on Windows or Bash on Linux/macOS
- Docker Compose when this repository manages LocalStack
- AWS CLI or `awslocal` for fixtures and black-box resource checks
- `curl` for the Bash health check

The exam baseline is Terraform 1.6. The repository bounds the AWS provider to
5.100.0 because that combination is tested here; this is not represented as an
official exam provider version.

## Quick start

Copy `.env.example` to `.env` if you need to override the LocalStack port or
use an already-running endpoint.

PowerShell:

~~~powershell
pwsh ./scripts/localstack-up.ps1
pwsh ./scripts/lab.ps1 doctor
pwsh ./scripts/lab.ps1 list
pwsh ./scripts/lab.ps1 setup 00-hcl-collections
pwsh ./scripts/lab.ps1 grade 00-hcl-collections
pwsh ./scripts/lab.ps1 reset 00-hcl-collections -Force
~~~

Bash:

~~~bash
bash ./scripts/localstack-up.sh
bash ./scripts/lab.sh doctor
bash ./scripts/lab.sh list
bash ./scripts/lab.sh setup 00-hcl-collections
bash ./scripts/lab.sh grade 00-hcl-collections
bash ./scripts/lab.sh reset 00-hcl-collections --force
~~~

`localstack-up` first checks the configured endpoint. It reuses a healthy
external LocalStack and creates nothing, or starts the service from
`compose.yaml` with a repository ownership label. `localstack-down` stops only
the labeled Compose service owned by this repository.

The default LocalStack service set is:

~~~text
s3,iam,sts,ec2,dynamodb,sqs
~~~

An existing endpoint that exposes only some of those services will fail
`doctor` or the relevant lab setup rather than being modified.

## Lab track

| Lab | Time | Runtime | Professional focus |
|---|---:|---|---|
| `00-hcl-collections` | 15m | local | CSV decoding, complex types, stable `for_each`, deterministic outputs |
| `10-lifecycle-import-drift` | 45m | LocalStack | CLI/import blocks, state ownership, `state rm`, drift, refresh-only |
| `20-dynamic-validation` | 45m | local | dynamic blocks, validation, conditions, checks, `terraform test`, sensitivity |
| `30-module-refactor` | 60m | local | same-state module refactor, `moved`, resource ID stability, interface evolution |
| `40-provider-auth-alias` | 45m | LocalStack | provider graph, aliases, child mappings, auth, lockfiles, troubleshooting |
| `50-remote-state-automation` | 90m | LocalStack | S3 backend migration, DynamoDB locking, remote state, saved-plan automation |
| `60-debugging` | 60m | local | Core/language/provider/state fault isolation and drift recovery |
| `70-capstone` | 90m | LocalStack | exact data selection, CSV policy, modules, split state, handoff invariants |

HCP Terraform objective 6 is multiple-choice only in the official content
list, so it is covered by scenario questions under
`questions/hcp-terraform/`, not by a fake local HCP service.

Recommended order: `00 → 20 → 10 → 30 → 40 → 50 → 60 → 70`.

## Runner commands

~~~text
lab doctor
lab list
lab setup <id>
lab grade <id>
lab reset <id> [--force | -Force]
~~~

The runner:

1. validates the lab ID and required LocalStack services;
2. creates only `.work/<id>`;
3. assigns a unique run ID for resource names;
4. injects mock credentials through the process environment;
5. invokes lab-specific setup and black-box grading when present;
6. destroys resources in the documented dependency order before removing work.

Reset never performs a repository-wide state deletion and does not delete
committed lock files.

## Repository checks

Static checks use Terraform 1.6.6 and do not require LocalStack:

~~~powershell
pwsh ./scripts/check.ps1
~~~

~~~bash
bash ./scripts/check.sh
~~~

They validate metadata, formatting, and every valid Terraform root. The broken
starter in `60-debugging` is explicitly marked `starter_expected_failure` and
is not misreported as repository damage; its baseline and solution are still
validated.

Integration checks start an isolated LocalStack instance, apply solutions,
grade actual state/resources, and reset them. CI separates static and
LocalStack workflows so infrastructure failures are distinguishable from HCL
failures.

## Safety boundaries

- The default path accepts loopback LocalStack endpoints only.
- Set `TFPRO_ALLOW_NONLOCAL_ENDPOINT=1` only after reviewing every lab; this is
  not the supported main track.
- Never use real credentials in `.env`, `.tf`, `.tfvars`, backend files, tests,
  or fixtures.
- No lab creates a permanent IAM access key or grants `FullAccess`.
- Backend credentials come from the AWS environment chain.
- S3/DynamoDB teardown order is consumer, producer, backend bootstrap.
- If reset cannot prove scoped cleanup, it preserves the work directory for
  recovery instead of deleting evidence.

## Official baseline

- [Certification and exam details](https://developer.hashicorp.com/certifications/infrastructure-automation)
- [Professional exam orientation](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-orientation)
- [Professional exam content list](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-review)
- [Professional learning path](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-study)
- [AWS import practice lab](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-import-block-AWS)
- [Terraform 1.6.6 S3 backend source documentation](https://github.com/hashicorp/terraform/blob/v1.6.6/website/docs/language/settings/backends/s3.mdx)

The lab progression also takes design inspiration from the checkpoint,
fixture, negative-invariant, and state-aware grading patterns in
[`zealvora/tfpro-challenges` snapshot
`b335712`](https://github.com/zealvora/tfpro-challenges/tree/b33571284569a9192ee89b95f4acb6d144a86885).
No challenge text or code is copied; the referenced repository did not publish
a license at review time.

The detailed remediation decisions and objective mapping are in
`TF_PRO_LABS_REMEDIATION_PLAN.md`.
