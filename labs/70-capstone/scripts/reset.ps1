param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$labDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$repoRoot = (Resolve-Path (Join-Path $labDir "../..")).Path
$separator = [System.IO.Path]::DirectorySeparatorChar
$workRoot = [System.IO.Path]::GetFullPath((Join-Path $repoRoot ".work")).TrimEnd($separator) + $separator
$workFull = [System.IO.Path]::GetFullPath($WorkDir)
if (-not ($workFull.TrimEnd($separator) + $separator).StartsWith($workRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to reset a path outside $workRoot"
}

$runId = (Get-Content -Raw -LiteralPath (Join-Path $workFull ".tfpro-run-id")).Trim()
$varsPath = Join-Path $workFull "app/lab.auto.tfvars.json"
$fixtureVars = if (Test-Path -LiteralPath $varsPath) { Get-Content -Raw -LiteralPath $varsPath | ConvertFrom-Json } else { $null }
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } elseif ($fixtureVars) { $fixtureVars.localstack_endpoint } else { "http://localhost:4566" }

function Invoke-AwsIgnore {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments 2>$null
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments 2>$null
    }
}

function Invoke-Destroy {
    param([string]$Root)
    if (-not (Test-Path -LiteralPath (Join-Path $Root "terraform.tfstate"))) { return $true }
    & terraform "-chdir=$Root" destroy -auto-approve -input=false
    return ($LASTEXITCODE -eq 0)
}

$app = Join-Path $workFull "app"
$network = Join-Path $workFull "network"
$fixture = Join-Path $workFull ".fixture"
$appClean = Invoke-Destroy $app
$networkClean = Invoke-Destroy $network

if (-not $appClean -or -not $networkClean) {
    Write-Warning "Candidate configuration could not destroy cleanly; using scoped LocalStack cleanup."
    $bucket = "tfpro-capstone-$runId"
    $name = "tfpro-capstone-$runId"
    Invoke-AwsIgnore s3 rm "s3://$bucket" --recursive | Out-Null
    Invoke-AwsIgnore s3api delete-bucket --bucket $bucket | Out-Null
    Invoke-AwsIgnore iam remove-role-from-instance-profile --instance-profile-name $name --role-name $name | Out-Null
    Invoke-AwsIgnore iam delete-instance-profile --instance-profile-name $name | Out-Null
    Invoke-AwsIgnore iam delete-role --role-name $name | Out-Null

    $groupIds = Invoke-AwsIgnore ec2 describe-security-groups --filters "Name=group-name,Values=$name" --query "SecurityGroups[].GroupId" --output text
    foreach ($groupId in @("$groupIds" -split "\\s+" | Where-Object { $_ })) {
        Invoke-AwsIgnore ec2 delete-security-group --group-id $groupId | Out-Null
    }
}

if (Test-Path -LiteralPath (Join-Path $fixture "terraform.tfstate")) {
    & terraform "-chdir=$fixture" destroy -auto-approve -input=false
    if ($LASTEXITCODE -ne 0) {
        throw "Fixture cleanup failed. The workspace was preserved at $workFull for recovery."
    }
}

Remove-Item -Recurse -Force -LiteralPath $workFull
Write-Host "Reset 70-capstone in application -> network -> fixture order."
