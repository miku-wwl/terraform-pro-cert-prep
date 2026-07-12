# Provider troubleshooting drill

For each symptom, identify the layer first: Terraform language/core, provider
installation, provider configuration, authentication, remote API, or state.

## Case A — Alias mapping

The plan reports both module outputs as `us-east-1`, even though the root declares
an `aws.recovery` provider in `us-west-2`.

Questions:

1. Does `terraform providers` show the expected child requirements?
2. Which right-hand provider reference is passed to `aws.recovery`?
3. Will changing only a region string repair a wrong module mapping?

## Case B — Endpoint

After fixing the mapping, apply fails while reading caller identity through the
recovery provider. The URL points to port `1`.

Questions:

1. Why did the defect remain hidden while that alias was unused?
2. Which root provider block owns the endpoint?
3. Which endpoint did the runner supply in `lab.auto.tfvars.json`?

## Case C — Credentials

Terraform reports `NoCredentialProviders` or cannot retrieve credentials.

Questions:

1. Are `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` present in the process
   environment?
2. Is an unexpected `profile` forcing a different source?
3. Is EC2 instance metadata being queried on a workstation?
4. Would embedding a key in `provider "aws"` fix the immediate symptom while
   creating a security defect?

## Case D — Region

AWS rejects the request because no region is configured, or a bucket is created
in the wrong region.

Questions:

1. Is `AWS_DEFAULT_REGION` being overridden by the explicit provider `region`?
2. Which aliased provider owns the resource in state?
3. Does the resource's provider region match the module slot?

## Case E — Installation and checksum

`terraform init` reports that a cached package does not match the checksums in
`.terraform.lock.hcl`.

Questions:

1. Is the lockfile corrupt, or is the local cache/mirror stale?
2. Does `terraform providers lock` include the target platform?
3. Why is deleting the lockfile an unsafe default response?
4. When is `terraform init -upgrade` appropriate?

Use a disposable copy for checksum experiments. Never corrupt the starter's
committed lockfile.
