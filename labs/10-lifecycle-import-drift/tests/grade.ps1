$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$workDir = if ($env:TFPRO_WORK_DIR) { $env:TFPRO_WORK_DIR } else { ".work/10-lifecycle-import-drift" }
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { "http://localhost:4566" }

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
}

Push-Location $workDir
try {
    $state = terraform state list
    if ($state -notcontains "aws_s3_bucket.legacy") { throw "Missing aws_s3_bucket.legacy in state" }
    if ($state -notcontains "aws_iam_role.publisher") { throw "Missing aws_iam_role.publisher in state" }
    if ($state -contains "aws_s3_object.runbook") { throw "Runbook object must not remain in Terraform state" }

    $location = terraform output -json unmanaged_runbook_location | ConvertFrom-Json
    Invoke-AwsLocal s3api head-object --bucket $location.bucket --key runbooks/bootstrap.txt | Out-Null

    terraform plan -detailed-exitcode -input=false -no-color | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Final Terraform plan must have no changes" }
}
finally {
    Pop-Location
}

Write-Host "PASS: imports, state ownership, remote object, and zero-change plan verified"
