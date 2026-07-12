# HCP Terraform Answer Key

## Q01

Answer: B.

- A is incorrect: an unmerged pull request normally produces a plan that
  cannot be applied.
- B is correct: a VCS-connected workspace normally reports a speculative plan
  on the pull request.
- C is incorrect: refresh-only is an explicit run mode for state
  reconciliation.
- D is incorrect: HCP Terraform does not create a Terraform CLI workspace for
  a pull request.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/ui

## Q02

Answer: C.

- A is incorrect: a valid standard plan is not discarded merely because
  auto-apply is disabled.
- B is incorrect: a VCS source does not by itself authorize apply.
- C is correct: without auto-apply, a change plan normally enters Needs
  Confirmation until an authorized user confirms or discards it.
- D is incorrect: a standard run does not become speculative after planning.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/states

## Q03

Answer: B.

- A is incorrect: the plan was calculated against an older state.
- B is correct: HCP Terraform discards a saved plan when another operation
  changes the workspace state before confirmation.
- C is incorrect: a stale saved plan is not automatically converted to another
  run mode.
- D is incorrect: all applicable runs coordinate through workspace state.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/modes-and-options

## Q04

Answer: `apply`.

`terraform apply -refresh-only` accepts the refreshed remote values into state
without planning ordinary infrastructure changes. A refresh-only plan alone is
read-only with respect to persisted state.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/modes-and-options

## Q05

Answer: B.

- A is incorrect: the service explicitly has no VCS connection.
- B is correct: an API workflow uploads a configuration version and queues a
  run programmatically.
- C is incorrect: CLI workspaces and a local backend do not provide the HCP
  Terraform API workflow requested.
- D is incorrect: a run trigger reacts to a source apply; it does not upload
  the destination's configuration.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/api-docs/run

## Q06

Answers: A, C, and D.

- A is correct: remote mode executes on HCP Terraform-managed infrastructure.
- B is incorrect: it reverses local mode's execution and state behavior.
- C is correct: local execution mode retains HCP Terraform state storage while
  Terraform commands execute locally.
- D is correct: agent mode uses an agent pool for private or isolated
  execution.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/api-docs/workspaces

## Q07

Answer: B.

- A is incorrect: the two features share a name but not a single
  implementation.
- B is correct: HCP workspaces organize configuration, state, runs, and access;
  CLI workspaces select separate state instances for one configuration.
- C is incorrect: CLI workspaces work without HCP Terraform.
- D is incorrect: HCP workspaces also retain state, configuration versions,
  run history, settings, and access controls.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces

## Q08

Answer: B.

- A is incorrect: write state permission exceeds an output-only consumer's
  need.
- B is correct: output-only access and an explicit consumer relationship limit
  both data visibility and scope.
- C is incorrect: admin grants workspace control far beyond reading outputs.
- D is incorrect: organization-wide state access expands the trust boundary
  unnecessarily.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/users-teams-organizations/permissions/project

## Q09

Answer: B.

- A is incorrect: CLI workspace selection is not an HCP RBAC boundary.
- B is correct: projects group related workspaces and support delegated,
  scoped permissions.
- C is incorrect: an output flag does not delegate management authority.
- D is incorrect: provider aliases select configurations, not HCP access
  boundaries.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces

## Q10

Answer: B.

- A is incorrect: ordinary variable sets are reusable configuration, not
  immutable policy.
- B is correct: a workspace-specific variable overrides the same key from a
  normal, non-priority variable set.
- C is incorrect: edit time is not the precedence rule.
- D is incorrect: HCP Terraform resolves precedence rather than rejecting the
  duplicate key.

Priority variable sets are an explicit exception and can override more
specific scopes; the question states that this set is non-priority.

Source:
https://developer.hashicorp.com/terraform/tutorials/cloud/cloud-multiple-variable-sets

## Q11

Answers: A and C.

- A is correct: the sensitive flag redacts routine presentation and prevents
  ordinary value display.
- B is incorrect: sensitivity does not guarantee exclusion from plan or state.
- C is correct: provider SDKs conventionally consume authentication through
  environment variables; credentials should not be hard-coded into Terraform
  input or provider configuration.
- D is incorrect: explicitly printing a value can disclose it despite its
  sensitive source.

Sources:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables  
https://developer.hashicorp.com/terraform/language/values/variables

## Q12

Answer: B.

- A is incorrect: cloud authorization remains in force and should be scoped by
  role policy and trust conditions.
- B is correct: HCP Terraform presents an OIDC workload identity, receives
  short-lived credentials, and discards the run environment afterward.
- C is incorrect: dynamic credentials are not intended for persistence in
  Terraform state.
- D is incorrect: the cloud platform must trust the HCP Terraform identity and
  authorize an appropriate role.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/dynamic-provider-credentials

## Q13

Answers: A and B.

- A is correct: separate identities support least privilege for read-oriented
  planning and mutating apply operations.
- B is correct: workload identity claims can include the run phase along with
  organization and workspace context.
- C is incorrect: dynamic credentials avoid requiring a shared permanent
  access key.
- D is incorrect: HCP Terraform selects the phase-specific identity through
  dynamic credential configuration, not resource-level aliases.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/dynamic-provider-credentials

## Q14

Answer: C.

- A is incorrect: a source plan is not the successful applied-state event
  described by run triggers.
- B is incorrect: run triggers exist specifically to queue a destination run.
- C is correct: a successful source apply queues the destination, while
  auto-applying a run-triggered plan is configured separately.
- D is incorrect: failed applies do not represent a successfully published
  upstream state.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/api-docs/run-triggers

## Q15

Answer: A.

- A is correct: mandatory failure can stop the run, whereas advisory failure
  records a warning and permits progress.
- B is incorrect: enforcement level determines whether a failed task blocks.
- C is incorrect: mandatory is more restrictive than advisory.
- D is incorrect: run tasks integrate external checks around run stages; they
  do not implement infrastructure providers.

Source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-tasks

## Q16

Answer: B.

- A is incorrect: advisory failures report information but do not interrupt
  the run.
- B is correct: soft mandatory is designed for authorized override, while hard
  mandatory blocks unless the policy set's override option grants an
  authorized exception.
- C is incorrect: current policy-set configuration can explicitly allow
  authorized override even for hard mandatory failures.
- D is incorrect: policy evaluation is part of the run before apply; it is not
  limited to post-provision review.

Source:
https://developer.hashicorp.com/terraform/enterprise/workspaces/policy-enforcement/manage-policy-sets

## Q17

Answers: A, B, and C.

- A is correct: policy sets can be connected to a VCS repository for versioned
  delivery.
- B is correct: the API and `tfe` provider support automated workflows.
- C is correct: individually managed policies can be maintained in the UI,
  although it is less suitable for large-scale policy development.
- D is incorrect: provider aliases have no role in policy publication.

Source:
https://developer.hashicorp.com/terraform/enterprise/workspaces/policy-enforcement/manage-policy-sets

## Q18

Answer: `multiple`.

The official content list labels objective 6, HCP Terraform collaboration, as
multiple-choice only. The repository keeps HCP practice as scenario questions
instead of claiming LocalStack or another tool reproduces the service.

Source:
https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-review
