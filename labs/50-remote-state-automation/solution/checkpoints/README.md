# Checkpoint overlays

The producer starts without a backend block, is applied to local state, and is
then changed to the final empty partial backend block before `init
-migrate-state`. The two small files in this directory make that state
transition explicit; they are not standalone Terraform roots.

Do not copy the remote form in before the initial local apply. Do not copy the
local form back after migration.
