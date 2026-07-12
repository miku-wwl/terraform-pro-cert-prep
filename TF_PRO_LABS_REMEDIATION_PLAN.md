# Terraform Professional Labs 整改施工文档

## 当前实施状态（2026-07-12）

本轮已经完成从旧 challenge 目录到统一 Professional lab 主线的施工：

| 阶段 | 状态 | 已交付 |
|---|---|---|
| Phase 0 | 完成 | 官方边界、Terraform 1.6.6、provider/LocalStack 决策 |
| Phase 1 | 完成 | 固定版本 Compose、外部实例复用、服务探测、安全启停 |
| Phase 2 | 完成 | metadata、`.work` runner、黑盒 grader、静态与 integration CI |
| Phase 3 | 完成 | 00/30/60 迁移增强，旧重复目录删除 |
| Phase 4 | 完成 | 10/20/40/50 新核心实验 |
| Phase 5 | 完成 | 70 capstone 与 HCP Terraform 场景题库 |
| Phase 6 | 部分完成 | 英文题面、timebox、points/checkpoints、cleanup 已完成；exam mode、4 小时组合练习、ADR/release notes 留作发布迭代 |

本机验收使用 Terraform 1.6.6 和隔离的 LocalStack 4.14.0，八个
reference solution 均完成 setup/apply/grade/reset；LocalStack 实验
10/40/50/70 的远端资源在 reset 后无残留。Linux 验收由
`.github/workflows/` 在干净 runner 上重复执行。

交付仓库保持 starter 状态：`starter/` 保留 TODO/故障/待迁移状态，
`solution/` 与 canonical grader 分离，`.work`、state、plan、日志和
`.terraform` 不进入版本控制。

> 状态：Implemented baseline（Phase 6 发布增强待续）
> 基线日期：2026-07-11  
> 目标考试：HashiCorp Certified: Terraform Authoring and Operations Professional（AWS）  
> 考试 Terraform 基线：1.6.x  
> 默认运行环境：LocalStack；真实 AWS 仅作为显式可选模式

## 1. 文档目的

本文件是本仓库从“零散 Terraform 练习”整改为“按官方考纲组织、可重复、可自动验收的 Terraform Professional 实验仓”的施工依据。

施工完成后，仓库需要同时满足：

1. 按官方 6 个考试域建立可追踪的覆盖矩阵。
2. Domain 1–5 以 hands-on labs 为主，Domain 6 使用情景式选择题。
3. 默认不需要真实 AWS 账号；LocalStack 能覆盖的内容全部走 LocalStack。
4. 每个 lab 可独立 setup、作答、grade、reset，不依赖其他 lab 的残留状态。
5. 验收配置、plan、state 和实际资源，而不是只比对文本答案。
6. 主测试环境严格兼容 Terraform 1.6.x，不误用更高版本才提供的功能。
7. Linux 命令体验贴近考试，同时为本地 Windows 提供 PowerShell 等价入口。

### 1.1 非目标

本次整改不做以下承诺：

- 不承诺 LocalStack 与真实 AWS 在 IAM enforcement、AssumeRole、网络和服务行为上完全等价。
- 不建设 HCP Terraform 的本地仿真环境。
- 不追随最新 Terraform 语法；考试主线只使用 Terraform 1.6 可用功能。
- 不复刻、猜测或宣传真实考试题目。
- 不用本仓成绩推断官方考试通过概率。
- 不强制唯一实现；grader 验收结果和不变量。

## 2. 官方基线

施工与评审以以下官方资料为准：

- [认证与考试详情](https://developer.hashicorp.com/certifications/infrastructure-automation)
- [Professional Exam Orientation](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-orientation)
- [Professional Exam Content List](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-review)
- [Professional Learning Path](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-study)
- [AWS Import Practice Lab](https://developer.hashicorp.com/terraform/tutorials/pro-cert/pro-import-block-AWS)
- [Terraform 1.6.6 S3 Backend 文档源码](https://github.com/hashicorp/terraform/blob/v1.6.6/website/docs/language/settings/backends/s3.mdx)

必须保持以下版本事实：

- 官方当前标注考试测试 Terraform 1.6。
- AWS provider 的精确考试版本没有公开，不得把仓库选定的 provider 版本称为“官方考试版本”。
- HCP Terraform 域为 multiple-choice only。
- 官方没有公布各域权重、通过分数和固定 lab 数量；本仓不得自行宣称模拟分数等同官方成绩。

## 3. 当前仓库基线

### 3.1 可保留内容

- <code>labs/01-authoring</code>：适合作为 HCL collection 热身。
- <code>labs/02-module-refactor</code>：已有正确的 <code>moved</code> block 设计，可升级为核心实验。
- <code>labs/03-operations-workspaces</code>：可保留 CLI workspace 小练习。
- <code>labs/04-debugging</code>：已有故意失败 starter，可扩展为分层故障排查。
- <code>labs/aws-mock/01-s3-iam</code>：可作为 import、drift、data source 的素材。
- LocalStack provider endpoint 已有初步配置。

### 3.2 必须整改的问题

- <code>required_version = ">= 1.5.0"</code> 未锁定考试基线。
- AWS provider <code>~> 5.0</code> 范围过宽，且根模块没有提交 dependency lockfile。
- <code>scripts/check.sh</code> 没有验证 AWS labs。
- <code>scripts/reset.sh</code> 全仓删除 state 和 lockfile，可能留下无人管理的 LocalStack/AWS 资源。
- LocalStack 启动脚本固定容器名、端口及 <code>latest</code> 镜像，不会复用已有实例，也没有 readiness/service capability 检查。
- 根 README 仍声称所有场景只使用 <code>terraform_data</code>，与 AWS track 不一致。
- labs 没有统一 metadata、grader、时间限制、难度和 objective 映射。
- 现有 solution 与题面要求存在未说明差异。
- 没有 remote state、locking、automation、provider alias/auth、module version、HCP Terraform 场景题。

本机审计时还观察到：

- Terraform CLI 为 1.14.0，不是考试基线。
- AWS provider 宽约束实际解析到 5.100.0。
- 已运行的 LocalStack 为 4.14.0 community，endpoint 为 4566，但仅启用 IAM；不能直接支撑当前 S3/EC2/SQS labs。

## 4. 施工决策

### 4.1 版本策略

- 考试主线固定 Terraform <code>1.6.6</code>。
- 所有考试主线 root module 使用 <code>required_version = "~> 1.6.0"</code>。
- CI 以 1.6.6 为必过项，可增加当前稳定版作为兼容性观察项，但后者失败不得被误解为考试主线失败。
- AWS provider 选取一个经“Terraform 1.6.6 + 固定 LocalStack 镜像”完整 apply/destroy 验证的 5.x 版本。
- provider constraint 使用 patch/minor 有界范围；每个 root module 提交 <code>.terraform.lock.hcl</code>。
- lockfile 至少包含 <code>linux_amd64</code> 和 <code>windows_amd64</code> checksums。
- child module 不单独提交 lockfile；lockfile 属于 root module。

### 4.2 Terraform 1.6 功能边界

允许并应练习：

- <code>terraform test</code>
- variable validation
- resource precondition/postcondition
- <code>check</code> blocks
- import blocks
- <code>moved</code> blocks
- S3 backend + DynamoDB locking

不得进入考试主线：

- Terraform 1.7 才成熟提供的 provider mocking 工作流。
- 新版本的 ephemeral values、write-only arguments。
- S3 backend 的 <code>use_lockfile</code>。Terraform 1.6 应使用 <code>dynamodb_table</code> 完成 state locking。

其他必须写入测试与代码审查规则的边界：

- <code>.terraform.lock.hcl</code> 只锁 provider，不锁 Terraform CLI。
- Terraform 1.6 import block 不使用 <code>for_each</code>；需要批量导入时生成多个静态 import block 或使用 CLI 流程。
- 不使用 1.7 的 <code>removed</code> block；1.6 场景使用 <code>terraform state rm</code> 等可用流程。
- <code>check</code> 失败主要用于持续断言并报告 warning，阻断式输入/资源约束应使用 validation 或 pre/postcondition。
- backend block 不能引用 input variables 或 locals；使用 partial backend configuration 和环境凭证。
- <code>plan -refresh-only</code> 只生成计划；需要更新 state 时必须执行对应的 refresh-only apply。
- <code>sensitive = true</code> 只遮蔽常规 CLI 展示，不阻止值进入 state 或 plan。
- reusable child module 只声明 <code>required_providers</code>/<code>configuration_aliases</code>，provider configuration 放在 root module。

### 4.3 LocalStack 策略

- 学员仍使用标准 <code>terraform</code> CLI；LocalStack endpoint 配置由 runner/fixture 注入。
- 除 provider troubleshooting lab 外，不把 LocalStack plumbing 当成答题内容。
- mock credentials 通过环境变量提供，不写入 provider、backend 文件或仓库。
- 固定 LocalStack 镜像 tag，禁止 <code>latest</code>。
- <code>doctor</code> 必须检测 endpoint、edition、version、端口和每个 lab 所需服务。
- 支持复用用户已经运行的 LocalStack，不以容器名判断服务是否存在。
- S3 backend lab 必须启用持久化 volume；CI 可使用独立的临时实例。

默认服务集合：

~~~text
s3,iam,sts,ec2,dynamodb,sqs
~~~

能力边界：

| 能力 | 默认模式 | 说明 |
|---|---|---|
| S3、IAM CRUD、STS 基础调用 | LocalStack | 可作为主线 |
| VPC、subnet、EC2 mock、SG/rules | LocalStack | 可作为主线 |
| S3 backend、DynamoDB locking | LocalStack | 固定版本后做 integration smoke |
| AMI data source | LocalStack | fixture 预先注册 mock AMI |
| Auto Scaling | 可选 | 当前 LocalStack 方案/edition 可能受限，且仅代表 mock 行为 |
| 真实 assume-role 权限边界 | 部分 | LocalStack 只验证配置和部分调用语义 |
| HCP Terraform | 不适用 | 使用选择题 |
| Vault | 不适用 | 以敏感数据场景和官方文档分析为主 |

### 4.4 参考仓使用边界

参考 [zealvora/tfpro-challenges 固定快照 b335712](https://github.com/zealvora/tfpro-challenges/tree/b33571284569a9192ee89b95f4acb6d144a86885) 的设计模式：

- 连续 checkpoint。
- 不允许 destroy/recreate 的负面不变量。
- base fixture 和干扰资源。
- CSV/JSON 外部数据。
- 模块重构与 state 地址迁移同题。
- 同时验收配置、state 和实际资源。

不复制其题面和代码。参考仓当前没有 LICENSE，只能借鉴抽象设计思想。不得引入明文长期 access key、FullAccess、module-per-resource、默认 VPC、固定公共 AMI 或无保护的 state 删除流程。

## 5. 目标目录结构

整改完成后的主结构：

~~~text
.
├── .github/
│   └── workflows/
│       ├── terraform-check.yml
│       └── localstack-integration.yml
├── questions/
│   └── hcp-terraform/
│       ├── questions.yaml
│       ├── answers.yaml
│       └── README.md
├── labs/
│   ├── 00-hcl-collections/
│   ├── 10-lifecycle-import-drift/
│   ├── 20-dynamic-validation/
│   ├── 30-module-refactor/
│   ├── 40-provider-auth-alias/
│   ├── 50-remote-state-automation/
│   ├── 60-debugging/
│   └── 70-capstone/
├── scripts/
│   ├── lab.sh
│   ├── lab.ps1
│   └── lib/
├── compose.yaml
├── .env.example
├── .terraform-version
├── Makefile
├── README.md
└── TF_PRO_LABS_REMEDIATION_PLAN.md
~~~

单个 lab 的标准结构：

~~~text
labs/NN-name/
├── README.md
├── lab.yaml
├── starter/
│   ├── *.tf
│   └── .terraform.lock.hcl
├── fixtures/
│   ├── README.md
│   └── bootstrap data/scripts
├── tests/
│   ├── *.tftest.hcl
│   └── expected resource assertions
├── scripts/
│   ├── bootstrap.sh
│   ├── bootstrap.ps1
│   ├── validate.sh
│   └── validate.ps1
└── solution/
    ├── README.md
    └── *.tf
~~~

学员工作目录统一生成到 <code>.work/&lt;lab-id&gt;</code> 并加入 <code>.gitignore</code>。starter 必须保持不可变，reset 只删除对应 work 目录和该 lab 创建的资源。

## 6. Lab metadata 规范

每个 <code>lab.yaml</code> 至少包含：

~~~yaml
id: 30-module-refactor
title: State-safe module refactor
objectives:
  - 1e
  - 4a
  - 4b
  - 4d
difficulty: intermediate
timebox_minutes: 45
runtime: local
localstack_support: unsupported
terraform_version: 1.6.6
services: []
destructive: false
prerequisites:
  - 00-hcl-collections
invariants:
  - no_resource_replacement
  - stable_resource_ids
  - zero_add_change_destroy
~~~

字段约束：

- <code>objectives</code> 必须来自官方考纲编号。
- <code>timebox_minutes</code> 使用 15、30、45、60、90 分钟档。
- <code>runtime</code> 只能为 <code>local</code>、<code>localstack</code>、<code>localstack-optional-aws</code>。
- <code>localstack_support</code> 只能为 <code>required</code>、<code>optional</code>、<code>unsupported</code>。
- <code>destructive</code> 表示是否故意练习 state/resource 删除。
- <code>invariants</code> 是 grader 的核心输入，不等同于 solution 实现。

## 7. 统一命令接口

Linux/macOS/考试风格入口：

~~~bash
./scripts/lab.sh doctor
./scripts/lab.sh list
./scripts/lab.sh setup 30-module-refactor
./scripts/lab.sh grade 30-module-refactor
./scripts/lab.sh reset 30-module-refactor
~~~

Windows 等价入口：

~~~powershell
pwsh ./scripts/lab.ps1 doctor
pwsh ./scripts/lab.ps1 setup 30-module-refactor
pwsh ./scripts/lab.ps1 grade 30-module-refactor
pwsh ./scripts/lab.ps1 reset 30-module-refactor
~~~

Makefile 入口：

~~~bash
make check
make test
make test-localstack
make doctor
~~~

命令行为：

- <code>doctor</code>：只读检查 Terraform、Docker、LocalStack 和服务能力。
- <code>setup</code>：幂等创建 work 目录和 fixtures，不打开 solution。
- <code>grade</code>：不得复制或解析 solution；只验证结果与不变量。
- <code>reset</code>：仅操作目标 lab，先销毁 candidate 资源，再清 fixtures 和 work。
- CI 使用显式 <code>--force</code>；交互 reset 默认二次确认。

## 8. 验收框架

每个 lab 最少有四层验收。

### 8.1 静态层

- <code>terraform fmt -check</code>
- <code>terraform init -backend=false</code>
- <code>terraform validate</code>
- metadata/schema 校验
- 禁止真实 secret、禁止未批准 provider/source

### 8.2 Plan 层

- 使用 <code>terraform plan -out</code> 保存 plan。
- 使用 <code>terraform show -json</code> 检查 planned values 和 actions。
- 检查是否出现不允许的 delete、replace、target drift。
- zero-change 场景使用 <code>-detailed-exitcode</code>。

### 8.3 State 层

- 检查必要地址存在/不存在。
- 检查 import/moved 后 ID 是否保持。
- 检查旧地址不再拥有资源。
- 检查两个 state 不会同时管理同一对象。
- remote state lab 检查 backend key、locking 和 producer/consumer ownership。

### 8.4 实际资源层

- 使用 <code>awslocal</code> 或 LocalStack API 查询资源。
- 验证 tags、policy、SG rules、S3 objects、实例属性等。
- drift lab 必须先制造 out-of-band change，再验证检测和 reconciliation。
- cleanup 后确认该 lab 的资源前缀不存在。

grader 应接受多种正确实现。除非 objective 明确要求特定 meta-argument，否则不得用文本匹配强制学员复刻 solution。

## 9. 官方考纲到目标 Lab 的映射

| Objective | 能力 | 目标 Lab |
|---|---|---|
| 1a | init 及其 options | 50、60、70 |
| 1b | plan、saved plan、target/refresh modes | 10、50、70 |
| 1c | apply 配置或 saved plan | 10、50、70 |
| 1d | destroy 与安全清理 | 10、70 |
| 1e | import、drift、state、moved | 10、30、50、70 |
| 2a | validation、conditions、checks、tests | 20、60 |
| 2b | provider data sources | 10、20、40、70 |
| 2c | HCL functions/interpolation | 00、20、70 |
| 2d | meta-arguments/lifecycle | 20、30、70 |
| 2e | complex variables/outputs | 00、20、30、70 |
| 2f | sensitive data/Vault best practices | 20、40、questions |
| 3a | core/provider/module versions、lockfile | 40、50 |
| 3b | remote state | 50、70 |
| 3c | automation workflow | 50、60 |
| 3d | cross-configuration data | 50、70 |
| 4a | create module | 30、70 |
| 4b | use module | 30、70 |
| 4c | module refactor/versioning | 30、70 |
| 4d | monolith to modules | 30、70 |
| 5a | plugin architecture | 40、60 |
| 5b | alias/source/version/upgrade | 40、60 |
| 5c | authentication | 40 |
| 5d | provider troubleshooting | 40、60 |
| 6a | HCP Terraform run workflow | questions/hcp-terraform |
| 6b | HCP workspaces、configuration、access | questions/hcp-terraform |
| 6c | HCP provider credentials | questions/hcp-terraform |
| 6d | policy as code、governance | questions/hcp-terraform |

## 10. 分阶段施工

### 10.1 Phase 0：基线冻结与决策记录

目标：在改目录和脚本前固定版本、范围和可复现证据。

任务：

- [ ] 新增 <code>.terraform-version</code>，内容为 <code>1.6.6</code>。
- [ ] 在根 README 写明考试版本、AWS 主线、LocalStack 默认模式。
- [ ] 新增考纲覆盖矩阵。
- [ ] 记录选定 AWS provider 和 LocalStack 版本及 smoke test 结果。
- [ ] 保留整改前后目录映射。
- [ ] 明确 solution 使用政策和参考仓版权边界。

验收：

- 新贡献者能从 README 判断考试版本、运行模式和仓库边界。
- 没有“本仓等同真实考试”或“provider 为官方指定版本”等错误表述。

### 10.2 Phase 1：工具链与 LocalStack 平台

目标：建立可重复的本地运行环境。

任务：

- [ ] 新增固定镜像的 <code>compose.yaml</code>。
- [ ] 增加 LocalStack persistence volume 和 healthcheck。
- [ ] 实现外部 endpoint 复用，不按固定容器名判断。
- [ ] 实现 <code>lab.sh</code> 与 <code>lab.ps1</code> 的 doctor/list/setup/reset 骨架。
- [ ] 把 mock AWS credentials 移到 runner 环境变量。
- [ ] 生成 provider override 到 work 目录。
- [ ] 重写 reset，只清理单个 lab。
- [ ] lockfile 不再作为 reset 目标。
- [ ] 增加 unique run ID、resource prefix 和统一 tags。

验收：

- 已有 4566 实例时不创建冲突容器。
- service 缺失时 doctor 明确列出缺失服务。
- setup 连续运行两次结果一致。
- reset 一个 lab 不影响其他 lab。
- LocalStack 重启后 remote-state 数据按设计保留。

### 10.3 Phase 2：Lab 框架和 CI

目标：在迁移内容前先固定统一合同。

任务：

- [ ] 定义并验证 <code>lab.yaml</code> schema。
- [ ] 实现 <code>.work</code> 生命周期。
- [ ] 实现静态、plan、state、resource 四层 grader。
- [ ] 增加 offline CI：fmt、validate、metadata、unit tests。
- [ ] 增加 LocalStack integration CI。
- [ ] 缓存 provider，但不提交 <code>.terraform</code>。
- [ ] 为故意失败 starter 增加 expected-failure manifest。
- [ ] CI 确认每个 solution 可 setup/apply/grade/reset。

验收：

- PR 不启动 LocalStack也能快速完成静态检查。
- integration workflow 能从空环境启动并完整清理。
- 故意失败题不会被误报为仓库损坏。

### 10.4 Phase 3：迁移和精炼现有 Labs

#### 00-hcl-collections

来源：当前 <code>01-authoring</code>。

施工：

- [ ] 保留 map/object、for expression、filter、for_each 和 outputs。
- [ ] 加入一个 CSV 或 JSON fixture。
- [ ] 要求稳定排序，避免 set/list 顺序导致 grader 抖动。
- [ ] 补 variable validation 和一个纯 plan-time test。
- [ ] 时间限制 15–20 分钟。

#### 30-module-refactor

来源：当前 <code>02-module-refactor</code>。

施工：

- [ ] setup 必须先 apply monolith，记录三个原始 resource IDs。
- [ ] 学员在同一个 state 上创建 module 并迁移地址。
- [ ] 同时覆盖 declarative <code>moved</code> 和命令式 <code>terraform state mv</code> 的适用场景。
- [ ] 验收 <code>0 add / 0 change / 0 destroy</code> 和 ID 稳定。
- [ ] module 增加明确 input/output contract 和 <code>required_providers</code>。
- [ ] 增加 v1/v2 module interface 演进任务，覆盖 4c。

#### 60-debugging

来源：当前 <code>04-debugging</code>。

施工：

- [ ] 保留现有 reference/local 拼写错误作为初级 checkpoint。
- [ ] 增加 language、core、provider、state 四类故障。
- [ ] 包含错误 endpoint、错误 provider alias、stale lockfile 或 checksum 场景。
- [ ] 要求使用 <code>TF_LOG</code> 和错误分层，不仅修到 validate 通过。
- [ ] grader 验证最终资源，而不是只验证无报错。

#### CLI workspaces

当前 <code>03-operations-workspaces</code> 不再作为独立主线：

- [ ] 保留为 50 remote-state lab 的前置小节或附录。
- [ ] README 明确区分 CLI workspace 与 HCP Terraform workspace。
- [ ] 不把 CLI workspace 宣传为所有多环境架构的默认答案。

#### AWS mock track

- [ ] <code>01-s3-iam</code> 内容拆入 10 和 20。
- [ ] <code>02-network-services</code> 的 VPC/SG 内容移入 70。
- [ ] SQS 作为 extension，不占官方主线时间。
- [ ] 主线迁移完成后删除重复旧目录；使用 <code>git mv</code> 尽量保留历史。

### 10.5 Phase 4：新增核心 Labs

#### 10-lifecycle-import-drift

场景：接手 state 丢失或未纳管的遗留 AWS 资源。

LocalStack 服务：S3、IAM、EC2、STS。

任务：

- [ ] bootstrap 创建未纳管 S3 object、IAM role 或 SG rule。
- [ ] 使用 CLI import 接管一类资源。
- [ ] 使用 import block 接管另一类资源。
- [ ] 输出并检查复杂 <code>for_each</code> 地址。
- [ ] 制造 out-of-band tag/rule/object drift。
- [ ] 使用普通 plan 与 refresh-only workflow 分析差异。
- [ ] 从 state 移除对象但不删除实际资源。
- [ ] 最终由明确 owner 完成 destroy/cleanup。

关键不变量：

- import 不得重建资源。
- state rm 不得删除远端对象。
- 不允许两个 state 同时拥有同一资源。
- reset 后无 orphan。

#### 20-dynamic-validation

场景：消费 CMDB 导出的 CSV/JSON，生成安全组或服务配置。

任务：

- [ ] <code>csvdecode</code>/<code>jsondecode</code>。
- [ ] list/set/map/object 转换和稳定 key。
- [ ] <code>count</code> 与 <code>for_each</code> 地址稳定性对比。
- [ ] variable validation。
- [ ] precondition/postcondition。
- [ ] <code>check</code> block。
- [ ] <code>terraform test</code>。
- [ ] 敏感值只使用 dummy data，展示 <code>sensitive = true</code> 仍会进入 state 的事实。

关键不变量：

- 外部数据顺序变化不得无故替换使用稳定 key 的资源。
- 非法端口/CIDR/环境值必须在适当阶段失败。
- 不允许真实 secret 进入仓库。

#### 40-provider-auth-alias

场景：平台团队对不同 region/account/workload 使用不同 provider 配置。

任务：

- [ ] provider aliases。
- [ ] root module provider 配置与 child module <code>providers</code> mapping。
- [ ] child module <code>configuration_aliases</code>。
- [ ] provider source/version constraint。
- [ ] lockfile 和 <code>terraform init -upgrade</code>。
- [ ] 环境变量、shared profile、assume-role 配置分析。
- [ ] 排查错误 endpoint、region、alias、credentials 和 checksum。

边界：

- 默认 LocalStack 只验证配置与基础调用。
- 真实权限拒绝/role boundary 为显式可选 AWS extension。
- 不创建永久 IAM access key，不授予 FullAccess。

#### 50-remote-state-automation

场景：网络团队和应用团队拆分 state ownership。

LocalStack 服务：S3、DynamoDB、EC2。

任务：

- [ ] 独立 bootstrap 创建 backend bucket 和 DynamoDB lock table。
- [ ] local state 迁移到 S3 backend。
- [ ] 练习 <code>-migrate-state</code>、<code>-reconfigure</code> 和 backend partial configuration。
- [ ] producer root 输出 subnet/SG 信息。
- [ ] consumer root 使用 <code>terraform_remote_state</code>。
- [ ] 制造和分析 state lock contention。
- [ ] saved plan + approved apply。
- [ ] <code>-detailed-exitcode</code> 与 JSON plan 用于 automation。
- [ ] 正确 teardown：consumer → producer → backend bootstrap。

关键不变量：

- Terraform 1.6 使用 DynamoDB locking。
- backend credentials 只从环境变量获取。
- producer/consumer 不共同管理同一对象。
- automation 不使用交互输入。

### 10.6 Phase 5：Capstone 与 HCP 题库

#### 70-capstone

目标：60–90 分钟、多个 checkpoint、接近考试评分方式的综合题。

建议场景：

- fixture 创建 central VPC、同名干扰 subnet 和未纳管资源。
- 从 CSV 创建 SG rules。
- 使用 <code>aws_ami</code> data source 选择 fixture AMI。
- 创建 EC2、launch template、IAM role/profile、S3 object。
- 把 monolith 无损迁移到 modules。
- 拆分 network/app state。
- 通过 remote state 共享最小输出。
- 制造一次 drift 并修复。
- 最终 plan 不包含非预期 replace/destroy。

ASG 作为扩展 checkpoint：

- LocalStack edition 支持时实际 apply。
- 不支持时只做配置/plan 审查，并明确其验证级别。
- 可选真实 AWS 模式必须有成本提示、allowed account guard 和显式确认。

#### questions/hcp-terraform

题型：

- best answer。
- multiple select。
- fill-in-the-blank。

覆盖：

- HCP run lifecycle、run modes。
- VCS/CLI/API-driven workflows。
- run tasks、run triggers。
- projects/workspaces。
- variable sets、sensitive variables、dynamic credentials。
- teams、permissions、access management。
- Sentinel/policy enforcement 与 governance。

每题必须有：

- 正确答案。
- 为什么正确。
- 其他选项为什么不正确。
- 官方文档 URL。
- objective ID。

### 10.7 Phase 6：考试模式和发布

任务：

- [ ] 新增 exam mode，不展示 solution 和 grader 细节。
- [ ] 提供 4 小时组合练习，但不宣称其分数等于官方成绩。
- [ ] 题面以英文为主，中文可作为非考试模式注释。
- [ ] 给每个 lab 添加 timebox、points/checkpoints 和 cleanup 状态。
- [ ] 增加 contributor guide、architecture decision records 和 release notes。
- [ ] 发布前从全新 Windows 与 Linux 环境各跑一次。

验收：

- 学员无需搜索引擎也能仅靠题面、Terraform/provider 官方文档完成实验。
- 每个 scenario 独立，可任意顺序运行。
- solution 只展示一种可行实现，grader 接受其他正确实现。

## 11. PR 切分建议

| PR | 内容 | 依赖 | 规模 |
|---|---|---|---|
| 01 | 文档、版本、README、覆盖矩阵 | 无 | S |
| 02 | compose、doctor、runner、safe reset | 01 | L |
| 03 | lab schema、workdir、grader、CI | 02 | L |
| 04 | 迁移 00、30、60 和 workspace 附录 | 03 | L |
| 05 | 新增 10、20 | 03 | L |
| 06 | 新增 40、50 | 02、03 | L |
| 07 | 新增 70 和 HCP questions | 04–06 | L |
| 08 | exam mode、跨平台 QA、v1.0 文档 | 07 | M |

每个 PR 必须：

- 保持主分支可运行。
- 更新 objective matrix。
- 给新增/迁移 lab 增加自动验收。
- 不混入无关格式化。
- 在描述中列出 LocalStack 和 Terraform 版本。

## 12. 安全和清理规则

1. 默认 endpoint 必须指向 localhost；真实 AWS 需要显式 mode。
2. 真实 AWS 模式必须校验 account ID allowlist。
3. 所有资源必须带 lab ID、run ID、managed-by tags。
4. bucket、role、SG 等全局名称使用唯一前缀。
5. fixtures 和 candidate resources 必须有单一 state owner。
6. import fixture 优先使用 <code>awslocal</code> 创建，避免 bootstrap state 和 candidate state 双重管理。
7. reset 不删除 dependency lockfile。
8. reset 不在未 destroy 的情况下静默删除 candidate state。
9. backend bootstrap 最后销毁。
10. 日志和 grader artifact 不得输出 secret。

## 13. Definition of Done

单个 lab 完成需要同时满足：

- [ ] objective IDs 有官方依据。
- [ ] starter 可从空环境 setup。
- [ ] solution 在 Terraform 1.6.6 上通过。
- [ ] Linux 和 PowerShell runner 行为一致。
- [ ] LocalStack 服务需求在 metadata 中声明。
- [ ] 至少包含一个正向验收和一个负面不变量。
- [ ] grader 不依赖 solution 文本。
- [ ] apply 后实际资源通过 API 验证。
- [ ] reset 后无残留资源和 work state。
- [ ] 没有真实 credentials/secrets。
- [ ] README 包含场景、任务、限制、时间和 cleanup。
- [ ] CI 覆盖静态层；需要 LocalStack 的题覆盖 integration 层。

仓库 v1.0 完成需要：

- [ ] Domain 1–5 所有子目标至少有一个明确练习或分析 checkpoint。
- [ ] Domain 6 所有子目标至少有一组带解释的情景题。
- [ ] 70 capstone 可在固定环境下完整运行。
- [ ] 全新 Windows 与 Linux 环境验证通过。
- [ ] 默认流程不需要真实 AWS 账号。
- [ ] 所有文档不夸大与官方考试的一致性。

## 14. 实施依赖

必需依赖：

- Terraform 1.6.6。
- Git。
- Docker；若使用用户提供的 external LocalStack endpoint，可不由本仓管理容器。
- Bash 入口或 PowerShell 7 入口至少一种。
- managed LocalStack 固定镜像及满足所需服务的 edition。
- 首次下载 provider 的网络，或预先配置的 provider mirror/cache。

按实现选择并必须在 README/doctor 中显式检查的依赖：

- AWS CLI v2 或 <code>awslocal</code>；也可由 runner 在 managed LocalStack 容器内调用 <code>awslocal</code>。
- Bash JSON 解析如使用 <code>jq</code>，必须声明版本；PowerShell 使用 <code>ConvertFrom-Json</code>。
- <code>curl</code> 或 PowerShell <code>Invoke-RestMethod</code> 用于 health/capability 检查。

依赖控制：

- 不把 <code>tflocal</code> 设为隐含前提；若提供，只作为可选便利入口。
- provider cache 只提升速度，测试必须能从空 cache 成功。
- backend client 和 AWS provider 是两个独立客户端，LocalStack endpoint 必须分别配置和验证。
- backend bootstrap 使用独立 local-state root，不能让一个 S3 backend 配置管理其自身 bucket/table。

## 15. 已知风险及控制

| 风险 | 影响 | 控制 |
|---|---|---|
| LocalStack 与 AWS 行为不完全一致 | 错误学习 provider/权限语义 | metadata 标注 fidelity；关键差异写入 README |
| LocalStack 版本或 edition 改变服务能力 | CI/本地突然失败 | 固定镜像；doctor capability check；版本升级单独 PR |
| AWS provider 升级改变 schema | starter/solution 漂移 | 有界 constraint + committed lockfile |
| Terraform 新文档展示高版本功能 | 误用考试版本外功能 | 以 1.6.6 文档和 CI 为准 |
| remote state 清理顺序错误 | state 丢失或 orphan | 强制 consumer → producer → backend |
| solution 泄露降低训练价值 | 无法模拟考试 | exam mode 隐藏 solution；默认先 grade |
| grader 过度匹配实现 | 拒绝替代正确答案 | 以 plan/state/resource invariants 为主 |

## 16. 推荐施工顺序

立即优先完成：

1. Phase 0：版本和范围冻结。
2. Phase 1：LocalStack、doctor 和安全 reset。
3. Phase 2：统一 lab contract 与 grader。
4. 先交付 10 lifecycle/import/drift。
5. 再升级 30 module-refactor。
6. 然后交付 50 remote-state-automation。
7. 最后扩展 provider、debugging、capstone 和 HCP 题库。

在平台层、版本层和验收层完成之前，不建议继续零散增加 AWS 资源题；否则会扩大重复配置、不可复现和清理风险。
