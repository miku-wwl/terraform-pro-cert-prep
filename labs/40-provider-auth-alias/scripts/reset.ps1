param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT.TrimEnd("/") } else { "http://localhost:4566" }
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../../..")).Path
$separator = [System.IO.Path]::DirectorySeparatorChar
$workRoot = [System.IO.Path]::GetFullPath((Join-Path $repoRoot ".work")).TrimEnd($separator) + $separator
$workFull = [System.IO.Path]::GetFullPath($WorkDir).TrimEnd($separator) + $separator
if (-not $workFull.StartsWith($workRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to reset a path outside $workRoot"
}

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    elseif (Get-Command aws -ErrorAction SilentlyContinue) {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
    else {
        throw "AWS CLI or awslocal is required for reset fallback."
    }
    if ($LASTEXITCODE -ne 0) {
        throw "AWS cleanup command failed: $($Arguments -join ' ')"
    }
}

function Test-BucketExists {
    param([string]$Bucket)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal s3api head-bucket --bucket $Bucket *> $null
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 s3api head-bucket --bucket $Bucket *> $null
    }
    return $LASTEXITCODE -eq 0
}

$varsFile = Join-Path $WorkDir "lab.auto.tfvars.json"
$namePrefix = if (Test-Path -LiteralPath $varsFile) {
    (Get-Content -Raw -LiteralPath $varsFile | ConvertFrom-Json).name_prefix
} else {
    $null
}

$destroyed = $false
if (Test-Path -LiteralPath (Join-Path $WorkDir "terraform.tfstate")) {
    $previousTroubleshootingEndpoint = $env:TF_VAR_troubleshooting_endpoint
    $env:TF_VAR_troubleshooting_endpoint = $endpoint
    try {
        terraform "-chdir=$WorkDir" destroy -auto-approve -input=false
        if ($LASTEXITCODE -eq 0) {
            $destroyed = $true
        }
        else {
            Write-Warning "Terraform destroy failed; using the lab-scoped S3 cleanup fallback."
        }
    }
    finally {
        $env:TF_VAR_troubleshooting_endpoint = $previousTroubleshootingEndpoint
    }
}

if (-not $destroyed -and $namePrefix) {
    foreach ($bucket in @("$namePrefix-primary", "$namePrefix-recovery")) {
        if (Test-BucketExists $bucket) {
            Invoke-AwsLocal s3api delete-bucket --bucket $bucket | Out-Null
        }
        if (Test-BucketExists $bucket) {
            throw "Bucket $bucket still exists; preserving $WorkDir for recovery."
        }
    }
}

Remove-Item -Recurse -Force -LiteralPath $WorkDir
Write-Host "Reset 40-provider-auth-alias without touching any other lab workspace."
