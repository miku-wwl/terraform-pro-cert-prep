# 00 · Deterministic service catalog transformations

**Timebox:** 15 minutes  
**Runtime:** local only; no LocalStack or cloud credentials  
**Terraform:** 1.6.6 (`~> 1.6.0`)

## Scenario

平台团队每天收到一份 CMDB 导出的 CSV。CSV 的行顺序不稳定，但 Terraform 资源地址必须以服务名为身份，不能因为上游重新排序而改变。本题要求把原始字符串转换为有类型的复杂 collection，再用稳定的 `for_each` key 创建本地资源。

这是热身题。目标不是写最多的 HCL，而是在限定时间内快速、准确地完成 `csvdecode`、类型转换、过滤、分组、排序和测试。

## Start

从仓库根目录执行统一 runner（可用时）：

```bash
bash ./scripts/lab.sh setup 00-hcl-collections
```

也可以直接在 starter 中练习：

```bash
cd labs/00-hcl-collections/starter
terraform init -backend=false
terraform validate
```

starter 故意保留了语义错误。完成任务后从仓库根目录运行
`pwsh ./scripts/lab.ps1 grade 00-hcl-collections`（或 Bash 等价命令）。
runner 会把只读的 canonical tests 临时复制到工作目录中。不要通过修改
`tests/` 或 fixture 让测试变绿。

## Tasks

只修改工作副本中的 Terraform 配置，完成以下 checkpoint：

1. 解码 `var.catalog_file` 指向的 CSV，并把每行规范化为 object：
   - `name`、`owner`、`environment`、`tier` 为去除首尾空白后的 string；
   - `port` 为 number；
   - `enabled` 为 bool。
2. `target_environment` 只接受 `dev`、`stage`、`prod`。非法值必须由 variable validation 在 plan 阶段拒绝，并给出可行动的错误信息。
3. 只选择目标环境中 `enabled = true` 的服务。
4. 用服务名作为 `terraform_data.service` 的 `for_each` key。CSV 行号不能成为资源身份。
5. 生成并输出：
   - 按名称升序排列的服务名；
   - 可直接读出的完整资源地址；
   - 以 owner 分组、组内按服务名排序的 `map(list(string))`；
   - 以服务名为 key 的 typed service profile。
6. 使用提供的 tests 证明默认 CSV 和重排后的 CSV 得到相同的稳定 key 与排序输出，并证明未知环境会失败。

不要硬编码 `api`、`worker` 等 fixture 中的服务名来构造结果。

## Required result

默认 `prod` 输入必须得到：

```text
active_service_names = ["api", "metrics", "worker"]
managed_service_addresses = [
  "terraform_data.service[\"api\"]",
  "terraform_data.service[\"metrics\"]",
  "terraform_data.service[\"worker\"]",
]
```

同时满足：

- `admin` 被排除，因为它属于 `dev` 且未启用；
- `api` 的 `port` 是 number `443`，不是 string `"443"`；
- owner 分组中每个 list 都稳定排序；
- 将 `catalog_file` 改为 `fixtures/services-reordered.csv` 时，所有 `terraform_data.service` 地址保持不变；
- `target_environment = "qa"` 在 plan 阶段失败。

## Verification

```bash
terraform fmt -check
terraform validate
terraform plan
```

随后使用统一 runner 执行 grade；测试应报告 3 个 run 全部通过。也可以用以下命令观察中间值：

```bash
terraform console
```

```hcl
local.catalog_rows
local.normalized_services
local.selected_services
```

## Invariants

- CSV 重排行不能改变稳定资源 key。
- 任何需要稳定展示的 list 都必须显式排序。
- disabled row 不得进入资源集合。
- 未知环境不得静默生成空计划。
- 测试验证行为，不匹配某一种 solution 文本。

## Cleanup

本题没有云资源。若直接在 starter 中执行过 apply：

```bash
terraform destroy
```

统一 runner 的 `reset` 只应删除本题对应的 `.work/00-hcl-collections`。

## Official references

- [Types and values](https://developer.hashicorp.com/terraform/language/expressions/types)
- [`for` expressions](https://developer.hashicorp.com/terraform/language/expressions/for)
- [`csvdecode`](https://developer.hashicorp.com/terraform/language/functions/csvdecode)
- [`for_each`](https://developer.hashicorp.com/terraform/language/meta-arguments/for_each)
- [Terraform tests](https://developer.hashicorp.com/terraform/language/tests)
