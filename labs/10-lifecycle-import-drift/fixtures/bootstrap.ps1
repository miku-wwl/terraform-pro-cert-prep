$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { "http://localhost:4566" }
$runId = if ($env:TFPRO_RUN_ID) { $env:TFPRO_RUN_ID } else { "manual" }
$workDir = if ($env:TFPRO_WORK_DIR) { $env:TFPRO_WORK_DIR } else { ".work/10-lifecycle-import-drift" }
$bucket = "tfpro-lifecycle-$runId"
$role = "tfpro-lifecycle-$runId-publisher"
$trustPolicy = Join-Path $PSScriptRoot "trust-policy.json"
$runbook = Join-Path $PSScriptRoot "runbook.txt"

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
}

try {
    Invoke-AwsLocal s3api head-bucket --bucket $bucket 2>$null
}
catch {
    Invoke-AwsLocal s3api create-bucket --bucket $bucket | Out-Null
}

Invoke-AwsLocal s3api put-bucket-tagging --bucket $bucket --tagging 'TagSet=[{Key=managed_by,Value=terraform},{Key=owner,Value=platform},{Key=lab,Value=10-lifecycle-import-drift}]'
Invoke-AwsLocal s3api put-object --bucket $bucket --key runbooks/bootstrap.txt --body $runbook --content-type text/plain | Out-Null

try {
    Invoke-AwsLocal iam get-role --role-name $role 2>$null | Out-Null
}
catch {
    Invoke-AwsLocal iam create-role --role-name $role --description "Publishes legacy deployment metadata." --assume-role-policy-document "file://$trustPolicy" | Out-Null
}

Invoke-AwsLocal iam tag-role --role-name $role --tags `
    "Key=managed_by,Value=terraform" `
    "Key=owner,Value=platform" `
    "Key=lab,Value=10-lifecycle-import-drift"

$vars = @{
    legacy_bucket_name = $bucket
    legacy_role_name = $role
    localstack_endpoint = $endpoint
} | ConvertTo-Json
Set-Content -LiteralPath (Join-Path $workDir "lab.auto.tfvars.json") -Value $vars
Write-Host "Created fixture bucket $bucket and role $role"
