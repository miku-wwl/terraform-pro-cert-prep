$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false

$workDir = if ($env:TFPRO_WORK_DIR) { $env:TFPRO_WORK_DIR } else { ".work/50-remote-state-automation" }
$workDir = (Resolve-Path -LiteralPath $workDir).Path
$runtime = Get-Content -Raw -LiteralPath (Join-Path $workDir "lab.runtime.json") | ConvertFrom-Json
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { $runtime.endpoint }

function Invoke-Terraform {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [int[]]$ExpectedExitCodes = @(0)
    )

    & terraform "-chdir=$Root" @Arguments
    $exitCode = $LASTEXITCODE
    if ($exitCode -notin $ExpectedExitCodes) {
        throw "terraform -chdir=$Root $($Arguments -join ' ') exited $exitCode"
    }
    return $exitCode
}

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
    if ($LASTEXITCODE -ne 0) {
        throw "AWS CLI command failed: $($Arguments -join ' ')"
    }
}

function Assert-StateContainsExactly {
    param([string]$Root, [string[]]$Expected)

    $actual = @(& terraform "-chdir=$Root" state list | Where-Object { $_ -notmatch '^data\.' })
    if ($LASTEXITCODE -ne 0) { throw "Could not read state in $Root" }
    $difference = Compare-Object -ReferenceObject @($Expected | Sort-Object) -DifferenceObject @($actual | Sort-Object)
    if ($difference) {
        throw "Unexpected state ownership in $Root. Expected: $($Expected -join ', '); actual: $($actual -join ', ')"
    }
}

$bootstrap = Join-Path $workDir "backend-bootstrap"
$producer = Join-Path $workDir "producer"
$consumer = Join-Path $workDir "consumer"
$producerBackend = Join-Path $workDir "backend-producer.hcl"
$consumerBackend = Join-Path $workDir "backend-consumer.hcl"

foreach ($backendFile in @($producerBackend, $consumerBackend)) {
    $backendText = Get-Content -Raw -LiteralPath $backendFile
    if ($backendText -match "(?i)(access_key|secret_key|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)") {
        throw "Backend configuration must not contain credentials: $backendFile"
    }
}

[void](Invoke-Terraform -Root $bootstrap -Arguments @("init", "-input=false", "-no-color"))
[void](Invoke-Terraform -Root $bootstrap -Arguments @("validate", "-no-color"))
if (-not (Test-Path -LiteralPath (Join-Path $bootstrap "terraform.tfstate"))) {
    throw "backend-bootstrap must retain local terraform.tfstate"
}
Assert-StateContainsExactly -Root $bootstrap -Expected @(
    "aws_dynamodb_table.locks",
    "aws_s3_bucket.state",
    "aws_s3_bucket_versioning.state"
)

$keyName = Invoke-AwsLocal dynamodb describe-table --table-name $runtime.lock_table_name --query "Table.KeySchema[0].AttributeName" --output text
if (($keyName | Out-String).Trim() -ne "LockID") {
    throw "Lock table partition key must be the case-sensitive string LockID"
}
$versioning = Invoke-AwsLocal s3api get-bucket-versioning --bucket $runtime.backend_bucket_name --query Status --output text
if (($versioning | Out-String).Trim() -ne "Enabled") {
    throw "Backend bucket versioning must be enabled"
}

[void](Invoke-Terraform -Root $producer -Arguments @("init", "-reconfigure", "-backend-config=$producerBackend", "-input=false", "-no-color"))
[void](Invoke-Terraform -Root $producer -Arguments @("validate", "-no-color"))
Assert-StateContainsExactly -Root $producer -Expected @(
    "aws_security_group.base",
    "aws_subnet.application",
    "aws_vpc.network"
)
$producerPlanExit = Invoke-Terraform -Root $producer -Arguments @("plan", "-detailed-exitcode", "-input=false", "-no-color") -ExpectedExitCodes @(0)

[void](Invoke-Terraform -Root $consumer -Arguments @("init", "-reconfigure", "-backend-config=$consumerBackend", "-input=false", "-no-color"))
[void](Invoke-Terraform -Root $consumer -Arguments @("validate", "-no-color"))
Assert-StateContainsExactly -Root $consumer -Expected @(
    "aws_security_group.application",
    "aws_security_group_rule.from_base"
)
$consumerPlanExit = Invoke-Terraform -Root $consumer -Arguments @("plan", "-detailed-exitcode", "-input=false", "-no-color") -ExpectedExitCodes @(0)

Invoke-AwsLocal s3api head-object --bucket $runtime.backend_bucket_name --key $runtime.producer_state_key | Out-Null
Invoke-AwsLocal s3api head-object --bucket $runtime.backend_bucket_name --key $runtime.consumer_state_key | Out-Null
if ($runtime.producer_state_key -eq $runtime.consumer_state_key) {
    throw "Producer and consumer must use distinct state keys"
}

$networkContract = (& terraform "-chdir=$producer" output -json network_contract) | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw "Could not read producer network_contract" }
$applicationContract = (& terraform "-chdir=$consumer" output -json application_contract) | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw "Could not read consumer application_contract" }
if (-not $networkContract.vpc_id -or -not $networkContract.application_subnet_id -or -not $networkContract.base_security_group_id) {
    throw "Producer network_contract is incomplete"
}
if ($applicationContract.subnet_id -ne $networkContract.application_subnet_id) {
    throw "Consumer did not use the producer subnet contract"
}

$automation = Join-Path $workDir "automation/plan-apply.ps1"
& pwsh -NoProfile -File $automation -Root consumer
if ($LASTEXITCODE -ne 0) { throw "PowerShell automation workflow failed" }
$jsonPlanPath = Join-Path $workDir "artifacts/consumer.json"
$jsonPlan = Get-Content -Raw -LiteralPath $jsonPlanPath | ConvertFrom-Json
if (-not $jsonPlan.format_version -or -not (Test-Path -LiteralPath (Join-Path $workDir "artifacts/consumer.tfplan"))) {
    throw "Automation must retain both a saved plan and its JSON representation"
}

$lockId = "$($runtime.backend_bucket_name)/$($runtime.producer_state_key)"
$lockItemPath = Join-Path $workDir ".tfpro-lock-item.json"
$lockKeyPath = Join-Path $workDir ".tfpro-lock-key.json"
$lockInfo = @{
    ID        = "00000000-0000-0000-0000-000000000050"
    Operation = "OperationTypePlan"
    Who       = "tfpro-grader"
    Version   = "1.6.6"
    Created   = (Get-Date).ToUniversalTime().ToString("o")
    Path      = $lockId
} | ConvertTo-Json -Compress
@{
    LockID = @{ S = $lockId }
    Info   = @{ S = $lockInfo }
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $lockItemPath
@{ LockID = @{ S = $lockId } } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $lockKeyPath

$lockInserted = $false
try {
    Invoke-AwsLocal dynamodb put-item --table-name $runtime.lock_table_name --item "file://$lockItemPath" --condition-expression "attribute_not_exists(LockID)"
    $lockInserted = $true

    & terraform "-chdir=$producer" plan -lock-timeout=0s -input=false -no-color *> $null
    if ($LASTEXITCODE -eq 0) {
        throw "Producer plan unexpectedly acquired a deliberately contended state lock"
    }
}
finally {
    if ($lockInserted) {
        Invoke-AwsLocal dynamodb delete-item --table-name $runtime.lock_table_name --key "file://$lockKeyPath" | Out-Null
    }
    Remove-Item -Force -ErrorAction SilentlyContinue -LiteralPath $lockItemPath, $lockKeyPath
}

[void](Invoke-Terraform -Root $producer -Arguments @("plan", "-detailed-exitcode", "-input=false", "-no-color") -ExpectedExitCodes @(0))
Write-Host "PASS: remote migration, ownership, DynamoDB locking, saved-plan automation, and zero-change plans verified"
