# Reference workflow

The solution is intentionally split across three Terraform roots and must be
executed in order.

1. Initialize/apply `backend-bootstrap` with local state.
2. Temporarily keep `producer` without a backend block, initialize/apply it,
   then enable `backend "s3" {}` and run `init -migrate-state -force-copy`
   with `backend-producer.hcl`.
3. Initialize `consumer` with `backend-consumer.hcl`, plan to a saved plan, and
   apply exactly that file.
4. Run the grader/automation checks.
5. Destroy consumer, producer, and backend bootstrap in that order.

The generated partial backend files contain endpoints, bucket/table names, and
keys but no credentials. Terraform 1.6 uses DynamoDB locking through
`dynamodb_table`; the newer S3 lockfile mechanism is outside this exam track.

The producer exports one object-valued contract. The consumer can read those
root outputs but owns no producer resource. Sensitive output display is not an
access-control boundary, so the contract is intentionally minimal.
