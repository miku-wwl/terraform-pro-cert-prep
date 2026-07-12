# One valid solution

This implementation keeps both AWS provider configurations in the root module,
passes static provider references into the child's declared alias slots, and
uses environment credentials supplied by the runner.

The important state invariant is that the recovery bucket is bound to
`provider["registry.terraform.io/hashicorp/aws"].recovery`. Other implementations
are acceptable if they preserve the same provider ownership, regions, tags, and
zero-change plan.
