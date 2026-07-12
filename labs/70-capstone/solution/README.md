# Reference approach

Apply `network` before `app`.

The network root filters the fixture by run ID and `tfpro_role = "central"` so
the same-named decoy is never selected. It converts the CSV into a typed map
keyed by the semantic rule key and excludes disabled rows. Its state publishes
only VPC, subnet, and security-group identifiers.

The application root reads that local-state contract and maps exactly three
values into `modules/application`. The child declares provider requirements but
contains no provider configuration. It owns the role/profile and manifest
bucket/object; it owns no VPC, subnet, security group, or rule.

The reference implementation is not a text template for grading. The grader
checks state boundaries, exact fixture IDs, required stable rule addresses,
the live S3 manifest, reordered-CSV behavior, and zero-change plans.
