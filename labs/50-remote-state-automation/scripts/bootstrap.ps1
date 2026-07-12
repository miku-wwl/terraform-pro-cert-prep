param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"

$labDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$starter = Join-Path $labDir "starter"
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT.TrimEnd("/") } else { "http://localhost:4566" }
$rawRunId = if ($env:TFPRO_RUN_ID) { $env:TFPRO_RUN_ID } else { "manual-$PID" }
$runId = ($rawRunId.ToLowerInvariant() -replace "[^a-z0-9-]", "-").Trim("-")
if (-not $runId) { throw "TFPRO_RUN_ID must contain at least one letter or digit." }
if ($runId.Length -gt 36) { $runId = $runId.Substring(0, 36).TrimEnd("-") }

$bucket = "tfpro-state-$runId"
$lockTable = "tfpro-lock-$runId"
$labPrefix = "tfpro-remote-$runId"
$producerKey = "runs/$runId/network.tfstate"
$consumerKey = "runs/$runId/application.tfstate"

if (Test-Path -LiteralPath $WorkDir) {
    throw "Work directory already exists: $WorkDir"
}
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
Get-ChildItem -Force -LiteralPath $starter | ForEach-Object {
    Copy-Item -Recurse -Force -LiteralPath $_.FullName -Destination $WorkDir
}

$bootstrapVars = @{
    aws_region             = "us-east-1"
    localstack_endpoint    = $endpoint
    backend_bucket_name    = $bucket
    lock_table_name        = $lockTable
} | ConvertTo-Json
Set-Content -LiteralPath (Join-Path $WorkDir "backend-bootstrap/lab.auto.tfvars.json") -Value $bootstrapVars

$producerVars = @{
    aws_region          = "us-east-1"
    localstack_endpoint = $endpoint
    lab_prefix          = $labPrefix
} | ConvertTo-Json
Set-Content -LiteralPath (Join-Path $WorkDir "producer/lab.auto.tfvars.json") -Value $producerVars

$consumerVars = @{
    aws_region             = "us-east-1"
    localstack_endpoint    = $endpoint
    lab_prefix             = $labPrefix
    backend_bucket_name    = $bucket
    lock_table_name        = $lockTable
    producer_state_key     = $producerKey
} | ConvertTo-Json
Set-Content -LiteralPath (Join-Path $WorkDir "consumer/lab.auto.tfvars.json") -Value $consumerVars

function Write-BackendConfig {
    param([string]$Path, [string]$Key)

    $content = @"
bucket                      = "$bucket"
key                         = "$Key"
region                      = "us-east-1"
dynamodb_table              = "$lockTable"
endpoints = {
  s3       = "$endpoint"
  dynamodb = "$endpoint"
}
use_path_style              = true
skip_credentials_validation = true
skip_metadata_api_check     = true
skip_region_validation      = true
skip_requesting_account_id  = true
"@
    Set-Content -LiteralPath $Path -Value $content
}

Write-BackendConfig -Path (Join-Path $WorkDir "backend-producer.hcl") -Key $producerKey
Write-BackendConfig -Path (Join-Path $WorkDir "backend-consumer.hcl") -Key $consumerKey

$runtime = @{
    run_id              = $runId
    endpoint            = $endpoint
    backend_bucket_name = $bucket
    lock_table_name     = $lockTable
    producer_state_key  = $producerKey
    consumer_state_key  = $consumerKey
} | ConvertTo-Json
Set-Content -LiteralPath (Join-Path $WorkDir "lab.runtime.json") -Value $runtime

Write-Host "Prepared starter roots for run $runId"
Write-Host "No infrastructure was created. Begin with backend-bootstrap."
