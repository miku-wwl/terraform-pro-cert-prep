# Reference approach

The solution decodes both external formats, normalizes strings to typed values,
filters before resource creation, and builds a map keyed by the rule's semantic
`key`. CSV row order therefore has no effect on Terraform resource addresses.

Input validation rejects an unsupported environment. Resource preconditions
reject malformed CIDRs and port ranges at plan time, while the `check` block is
used for a non-blocking cross-object assertion. The tests cover successful
typing/filtering, reordered input, invalid environment, and an invalid rule.

`training_token` is dummy data marked sensitive to demonstrate that redaction
is not encryption or state exclusion. Never substitute a real credential.
