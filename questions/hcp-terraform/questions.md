# HCP Terraform Questions

## Q01 - Pull request behavior

Type: best answer  
Objective: 6a

A VCS-connected workspace tracks the `main` branch. A contributor opens a pull
request without merging it. What should HCP Terraform normally create?

A. A standard run that can be applied to the workspace  
B. A speculative plan linked from the pull request  
C. A refresh-only apply  
D. A new CLI workspace

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/ui

## Q02 - Standard run confirmation

Type: best answer  
Objective: 6a

A VCS commit produces a successful plan with changes. The workspace does not
have auto-apply enabled. No policy or run task failed. What normally happens?

A. HCP Terraform silently discards the plan  
B. HCP Terraform applies because VCS is authoritative  
C. The run waits for a user with apply permission to confirm or discard it  
D. The run becomes a speculative plan

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/states

## Q03 - Saved plan becomes stale

Type: best answer  
Objective: 6a

A saved-plan run is waiting for confirmation. Another run is applied to the
same workspace first. What happens to the waiting saved plan?

A. It applies immediately after the other run  
B. HCP Terraform automatically discards it because state changed  
C. It is converted to refresh-only mode  
D. It bypasses the workspace state

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/modes-and-options

## Q04 - Refresh-only state update

Type: fill in the blank  
Objective: 6a

`terraform plan -refresh-only` reports drift but does not write the refreshed
state. To accept remote changes into state without changing remote objects, run
`terraform ______ -refresh-only`.

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/run/modes-and-options

## Q05 - API-driven workflow

Type: best answer  
Objective: 6a

An internal deployment service must upload generated Terraform configuration
and queue runs without a VCS connection or an interactive CLI. Which workflow
best fits?

A. VCS-driven only  
B. API-driven: create/upload a configuration version, then create a run  
C. CLI workspaces plus a local backend  
D. Run triggers without a configuration version

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/api-docs/run

## Q06 - Execution modes

Type: multiple select — choose three  
Objective: 6b

Which statements about HCP Terraform workspace execution modes are correct?

A. Remote mode runs Terraform on HCP Terraform-managed workers  
B. Local mode still runs Terraform remotely but stores state locally  
C. Local mode uses HCP Terraform primarily for state while execution is local  
D. Agent mode runs through an assigned self-hosted agent pool

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/api-docs/workspaces

## Q07 - Two meanings of workspace

Type: best answer  
Objective: 6b

Which statement correctly distinguishes HCP Terraform workspaces from
Terraform CLI workspaces?

A. They are aliases for the same state-selection command  
B. An HCP workspace is an infrastructure/state/RBAC boundary; a CLI workspace
   selects another state for one working directory  
C. CLI workspaces require an HCP organization  
D. HCP workspaces store only variable values

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces

## Q08 - Least-privilege state sharing

Type: best answer  
Objective: 6b

The application team needs only public output values from a network workspace.
Which access is the least privilege?

A. Read and write state  
B. Read outputs only, with the application workspace approved as a consumer  
C. Workspace admin  
D. Global remote-state access for every workspace

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/users-teams-organizations/permissions/project

## Q09 - Project-level delegation

Type: best answer  
Objective: 6b

An organization wants one platform team to manage a collection of related
workspaces without granting organization-owner permissions. What is the most
appropriate first boundary?

A. A shared CLI workspace  
B. An HCP Terraform project with scoped project/workspace permissions  
C. A sensitive Terraform output  
D. A provider alias

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces

## Q10 - Variable set override

Type: best answer  
Objective: 6b

A normal, non-priority variable set defines `instance_type = "small"`, and the
workspace defines `instance_type = "large"`. Which value is used?

A. `small`, because variable sets are always global policy  
B. `large`, because a workspace-specific variable overrides a normal variable
   set value  
C. Whichever value was edited most recently  
D. Terraform rejects duplicate keys

Official source:
https://developer.hashicorp.com/terraform/tutorials/cloud/cloud-multiple-variable-sets

## Q11 - Sensitive values

Type: multiple select — choose two  
Objective: 6c

Which statements are correct for a sensitive provider credential stored as an
HCP Terraform workspace variable?

A. Marking it sensitive prevents routine UI display  
B. Marking it sensitive guarantees the value can never enter state or a plan  
C. Provider authentication values are normally environment variables, not
   Terraform input variables embedded in configuration  
D. Sensitive values are safe to print from a provisioner

Official sources:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables
https://developer.hashicorp.com/terraform/language/values/variables

## Q12 - Dynamic credentials

Type: best answer  
Objective: 6c

Why are HCP Terraform dynamic provider credentials preferable to a long-lived
AWS access key stored in every workspace?

A. They disable AWS authorization checks  
B. HCP Terraform uses OIDC workload identity to obtain temporary,
   run-scoped credentials that are discarded after the operation  
C. They place credentials in Terraform state for reuse  
D. They remove the need for a cloud-side trust policy

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/dynamic-provider-credentials

## Q13 - Plan/apply identity separation

Type: multiple select — choose two  
Objective: 6c

An organization configures distinct AWS roles for plan and apply phases. Which
outcomes are valid?

A. The plan role can be granted read-oriented permissions separately from the
   apply role's mutation permissions  
B. HCP Terraform can include run-stage claims in workload identity  
C. Both roles must use the same permanent access key  
D. The apply role is selected with a provider alias in every resource

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/dynamic-provider-credentials

## Q14 - Run triggers

Type: best answer  
Objective: 6a

An application workspace has a run trigger whose source is the network
workspace. What event queues the downstream run, and does that imply auto-apply?

A. Any network plan; yes, downstream auto-apply is mandatory  
B. Any network commit; no workspace run is queued  
C. A successful source apply queues it; downstream auto-apply is a separate
   setting  
D. A failed source apply; downstream always retries it

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/api-docs/run-triggers

## Q15 - Run task enforcement

Type: best answer  
Objective: 6d

A post-plan security run task returns `failed`. Which statement is correct?

A. A mandatory task can block the run; an advisory task reports a warning and
   permits the run to continue  
B. Run tasks can never affect a run  
C. Advisory is more restrictive than mandatory  
D. Run tasks replace Terraform providers

Official source:
https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-tasks

## Q16 - Sentinel enforcement

Type: best answer  
Objective: 6d

Which statement most accurately describes current Sentinel enforcement?

A. Advisory failures always block apply  
B. Soft mandatory failures can be overridable; hard mandatory failures block
   unless the policy set explicitly permits an authorized override  
C. Hard mandatory policies can never be overridden under any configuration  
D. Sentinel evaluates only after resources are applied

Official source:
https://developer.hashicorp.com/terraform/enterprise/workspaces/policy-enforcement/manage-policy-sets

## Q17 - Policy set delivery

Type: multiple select — choose three  
Objective: 6d

Which are supported ways to publish or maintain policy sets at scale?

A. Connect a policy set to a version-control repository  
B. Manage it through HCP Terraform APIs or the `tfe` provider  
C. Use the web UI for individually managed policies  
D. Put Sentinel code in an AWS provider alias

Official source:
https://developer.hashicorp.com/terraform/enterprise/workspaces/policy-enforcement/manage-policy-sets

## Q18 - Exam delivery boundary

Type: fill in the blank  
Objective: 6

The official exam content list marks the HCP Terraform domain as
`________-choice only`; local labs should therefore teach these scenarios
without pretending to emulate the service.

Official source:
https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-review
