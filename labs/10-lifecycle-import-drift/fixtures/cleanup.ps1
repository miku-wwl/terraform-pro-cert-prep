$ErrorActionPreference = "Continue"

$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { "http://localhost:4566" }
$runId = if ($env:TFPRO_RUN_ID) { $env:TFPRO_RUN_ID } else { "manual" }
$bucket = "tfpro-lifecycle-$runId"
$role = "tfpro-lifecycle-$runId-publisher"

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
}

Invoke-AwsLocal s3api delete-object --bucket $bucket --key runbooks/bootstrap.txt 2>$null | Out-Null
Invoke-AwsLocal s3api delete-bucket --bucket $bucket 2>$null | Out-Null
Invoke-AwsLocal iam delete-role --role-name $role 2>$null | Out-Null
Write-Host "Cleaned fixture bucket $bucket and role $role"

