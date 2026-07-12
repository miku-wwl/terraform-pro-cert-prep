# Contributing a Professional Lab

Keep every contribution runnable from a clean clone and leave the committed
repository in starter state.

## Required lab shape

Each main-track lab uses:

~~~text
labs/NN-name/
├── lab.yaml
├── README.md
├── starter/
├── solution/
├── tests/
└── fixtures/ or scripts/   # when needed
~~~

`lab.yaml` must include `id`, `title`, `objectives`, `difficulty`,
`timebox_minutes`, `runtime`, `localstack_support`, `terraform_version`,
`services`, `destructive`, `prerequisites`, and `invariants`. Set
`starter_expected_failure: true` only when failure before plan is an explicit
debugging checkpoint.

## Starter and solution rules

- Starter code must preserve the intended challenge. Do not commit a solved
  candidate workspace.
- Solution is one valid implementation; graders should check outcomes and
  invariants rather than byte-for-byte equality.
- Keep canonical tests outside `starter/`. The runner copies them temporarily
  during grading.
- Root modules use `required_version = "~> 1.6.0"`.
- Reusable child modules declare provider requirements, but provider
  configurations remain in the root.
- Commit root `.terraform.lock.hcl` files with Windows and Linux checksums.
- Do not commit `.terraform/`, state, saved plans, logs, generated backend
  configuration, credentials, or real secrets.

## LocalStack rules

- Use unique names derived from `TFPRO_RUN_ID`.
- Accept only the runner-supplied loopback endpoint on the main track.
- Use environment credentials and bounded provider versions.
- A grader that creates drift or a lock must remove it in `finally`/`trap`.
- Reset must destroy in dependency order and remove only its own `.work/<id>`.
- If scoped cleanup cannot be proven, preserve the work directory for recovery.

## Verification

Before opening a change:

~~~powershell
pwsh ./scripts/check.ps1
pwsh ./scripts/verify-solutions.ps1 -LabId NN-name
~~~

or run the equivalent Bash runner commands. Verify that the candidate starter
still fails at least one required invariant, the solution passes, reset leaves
no remote objects, and the repository contains no runtime Terraform artifacts.

Official objective names and product behavior must be sourced from HashiCorp
documentation. Do not claim repository scores, provider versions, or lab counts
are official exam thresholds.
