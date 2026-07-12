# Reference repair

This configuration is the final reference state, not a fresh-start shortcut.
Apply it over the state produced by `scripts/bootstrap` so the `moved` block can
preserve the historical `local_file.service` instances.

The important repairs are deliberately spread across the Terraform lifecycle:

- Core version compatibility and a reproducible provider selection
- the canonical provider source and configured alias
- typed attribute and symbol references
- a resource-level move that carries all `for_each` instances
- reconciliation of the deleted worker manifest

Copying this directory to a new empty location demonstrates none of the state
or drift recovery requirements.

