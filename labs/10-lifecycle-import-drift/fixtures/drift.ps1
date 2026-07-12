$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$defaultWorkDir = Join-Path (Resolve-Path (Join-Path $PSScriptRoot "../../..")) ".work/10-lifecycle-import-drift"
$workDir = if ($env:TFPRO_WORK_DIR) { $env:TFPRO_WORK_DIR } else { $defaultWorkDir }
$varsPath = Join-Path $workDir "lab.auto.tfvars.json"
if (-not (Test-Path -LiteralPath $varsPath)) {
    throw "Missing $varsPath. Run the lab setup command first."
}
$fixture = Get-Content -Raw -LiteralPath $varsPath | ConvertFrom-Json
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { $fixture.localstack_endpoint }
$bucket = $fixture.legacy_bucket_name
$role = $fixture.legacy_role_name

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
}

Invoke-AwsLocal s3api put-bucket-tagging --bucket $bucket --tagging 'TagSet=[{Key=managed_by,Value=manual-change},{Key=owner,Value=operations},{Key=lab,Value=10-lifecycle-import-drift}]'
Invoke-AwsLocal iam update-role-description --role-name $role --description "Changed outside Terraform." | Out-Null
Write-Host "Introduced drift on bucket $bucket and role $role"
