# Reference approach

This directory represents the final configuration, after the stateful
checkpoints have already happened. It intentionally cannot reproduce the whole
exercise by itself.

1. Import the bucket, role, and runbook object into the starter state.
2. Record/compare the remote identifiers.
3. Remove `aws_s3_object.runbook` with `terraform state rm`.
4. Replace the candidate configuration with the final form shown here.
5. Apply output-only/state reconciliation changes and finish with a normal
   zero-change plan.

`imports.tf` keeps the declarative bucket import. The role remains the CLI
import checkpoint. The object has no final resource block because it remains
remotely available under a deliberately external owner.

Import does not recreate a remote object, and `state rm` does not delete it.
Those are state workflow invariants; they cannot be proven by comparing HCL
files alone, which is why the grader probes state and LocalStack.
