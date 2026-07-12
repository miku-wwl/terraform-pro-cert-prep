# Lab 40 — Provider authentication, aliases, and module wiring

Timebox: 45 minutes  
Runtime: LocalStack; real AWS authentication cases are analysis-only  
Terraform: 1.6.6  
Services: S3 and STS

## Scenario

The platform team owns one reusable storage module. The root module must instantiate
that module with a primary AWS provider in `us-east-1` and a recovery provider in
`us-west-2`. Credentials come from the standard AWS credential chain; provider
configuration must never contain access keys.

The starter contains two independent provider defects:

1. the recovery slot of the child module is wired to the default provider;
2. the aliased provider points at a deliberately invalid troubleshooting endpoint.

Fix the defects in that order. The first defect is visible in the plan; the second
appears when Terraform actually calls the aliased provider.

LocalStack validates provider configuration, module wiring, basic credential use,
STS calls, S3 CRUD, state ownership, and regional bucket placement. It does **not**
faithfully reproduce IAM authorization boundaries or `AssumeRole` enforcement.

## Start

```bash
bash ./scripts/lab.sh setup 40-provider-auth-alias
cd .work/40-provider-auth-alias
```

PowerShell:

```powershell
pwsh ./scripts/lab.ps1 setup 40-provider-auth-alias
Set-Location .work/40-provider-auth-alias
```

The runner exports disposable `test` credentials and writes only names, regions,
and the local endpoint to `lab.auto.tfvars.json`.

## Checkpoint 1 — Diagnose the provider graph

Run:

```bash
terraform providers
terraform plan
```

Inspect all of the following before editing:

- which module owns the two provider **configurations**;
- which module declares provider **requirements**;
- which root provider is passed to `aws.primary`;
- which root provider is incorrectly passed to `aws.recovery`;
- why a provider alias is a static reference rather than a value selected by a
  variable or expression.

Keep both provider configurations in the root. In the child module, declare
`configuration_aliases` and select `aws.primary` / `aws.recovery` explicitly.
Correct the root module's `providers` mapping so the recovery slot receives the
aliased root provider.

After the mapping is correct, an apply should expose the bad recovery endpoint.
Use the error's layer and address to identify the provider configuration involved,
then point both aliases at the runner-supplied LocalStack endpoint.

## Checkpoint 2 — Apply and verify

Apply the configuration:

```bash
terraform apply
terraform state list
terraform providers
```

Required result:

- `module.storage_pair.aws_s3_bucket.primary` uses the default root provider;
- `module.storage_pair.aws_s3_bucket.recovery` uses the aliased root provider;
- the provider-reported regions are `us-east-1` and `us-west-2`;
- both STS data sources return a non-empty account ID;
- no credentials appear in `.tf` files or saved variable files.

Do not solve the exercise by creating two module blocks with conditional provider
expressions. Provider references in a `providers` map are static.

## Checkpoint 3 — Version selection and lockfile

The root and child module constraints have different responsibilities:

- the root selects an intentionally bounded AWS provider release line;
- the reusable child declares the minimum compatible provider version;
- `.terraform.lock.hcl` records the root module's selected provider package;
- `.terraform-version` pins the Terraform CLI separately.

Run:

```bash
terraform init -upgrade
terraform providers
git diff -- .terraform.lock.hcl
```

Explain why `init -upgrade` may leave the lockfile unchanged when the newest
provider allowed by the constraint is already selected. Do not hand-edit a
checksum or commit `.terraform/`.

## Checkpoint 4 — Authentication analysis

Complete `AUTH_ANALYSIS.md`. Compare these cases:

- environment variables supplied by the runner;
- a named shared config/profile for a human workstation;
- an `assume_role` block in a root provider;
- short-lived workload identity or dynamic credentials in automation;
- hard-coded access keys in HCL or committed `.tfvars`.

The default LocalStack path uses only environment credentials. A real-AWS
`AssumeRole` exercise is deliberately analysis-only: LocalStack does not prove
the role's trust policy, permission boundary, or the caller's authorization.

Use `fixtures/provider-debug-cases.md` for the troubleshooting drill.

## Grade and reset

From the repository root:

```bash
bash ./scripts/lab.sh grade 40-provider-auth-alias
bash ./scripts/lab.sh reset 40-provider-auth-alias --force
```

PowerShell:

```powershell
pwsh ./scripts/lab.ps1 grade 40-provider-auth-alias
pwsh ./scripts/lab.ps1 reset 40-provider-auth-alias -Force
```

The grader checks formatting, provider initialization with the lockfile in
read-only mode, validation, plan, state provider addresses, Terraform tests, and
the two live LocalStack buckets. It does not compare your files to the solution.

## Official references

- [Provider configuration](https://developer.hashicorp.com/terraform/language/providers/configuration)
- [Providers within modules](https://developer.hashicorp.com/terraform/language/modules/develop/providers)
- [Dependency lock file](https://developer.hashicorp.com/terraform/language/files/dependency-lock)
- [`terraform init`](https://developer.hashicorp.com/terraform/cli/commands/init)
- [AWS provider authentication](https://registry.terraform.io/providers/hashicorp/aws/latest/docs#authentication-and-configuration)

The `solution/` directory shows one valid implementation. Try the grader before
opening it.
