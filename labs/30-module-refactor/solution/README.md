# Reference implementation

The final root uses module interface v2. Both module versions retain the
internal resource address `local_file.this` and render exactly the same managed
file content. The v2-only healthcheck is contract metadata, not part of the
existing resource payload, so the interface can evolve without changing the
three baseline files.

The intended sequence is:

1. Apply the starter monolith in the candidate work directory.
2. Refactor that same directory to the v1 root shape documented in
   `checkpoints/v1-root` and apply only state-address/output changes.
3. Change the module source and call shape to v2, run `terraform init`, and
   apply the output-only interface change.
4. Confirm a subsequent plan is empty and all recorded IDs are unchanged.

The `moved` blocks remain in the final root so another caller upgrading directly
from the monolith receives the same declarative migration.

