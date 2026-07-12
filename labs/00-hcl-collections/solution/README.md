# Reference solution notes

This is one valid implementation. The grader checks observable behavior rather than requiring these exact expressions.

The solution converts CSV strings before filtering, keys `for_each` by service name, uses grouping mode (`...`) for the owner index, and explicitly sorts every list exposed as ordered output.

Verify from this directory:

```bash
terraform init -backend=false
terraform fmt -check
terraform validate
```

Canonical tests 位于 lab 根目录的 `tests/`。统一 runner 会在 grade 时把它
临时复制到候选 root 内的 `.tfpro-tests/`，因为 Terraform 1.6 要求 test
directory 必须位于被测配置目录内部。

`required_version = "~> 1.6.0"` enforces the exam-track CLI boundary (`>= 1.6.0, < 1.7.0`). The repository selects Terraform 1.6.6 as its reproducible patch version. This root uses only Terraform's built-in `terraform_data` resource, so `terraform init` installs no external provider and does not generate a dependency lock file. `.terraform.lock.hcl` would lock provider packages, not the Terraform CLI; do not add an empty or fabricated lock entry.
