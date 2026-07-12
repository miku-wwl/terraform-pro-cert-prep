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
$workFull = [System.IO.Path]::GetFullPath($WorkDir).TrimEnd($separator) + $separator
if (-not $workFull.StartsWith($workRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing reset outside repository .work: $WorkDir"
}

$runtimePath = Join-Path $WorkDir "lab.runtime.json"
if (-not (Test-Path -LiteralPath $runtimePath)) {
    throw "Missing lab.runtime.json; refusing an unscoped cleanup"
}
$runtime = Get-Content -Raw -LiteralPath $runtimePath | ConvertFrom-Json
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { $runtime.endpoint }

function Invoke-AwsRaw {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
    return $LASTEXITCODE
}

function Test-StateObject {
    param([string]$Key)
    & {
        if (Get-Command awslocal -ErrorAction SilentlyContinue) {
            & awslocal s3api head-object --bucket $runtime.backend_bucket_name --key $Key *> $null
        }
        else {
            & aws --endpoint-url $endpoint --region us-east-1 s3api head-object --bucket $runtime.backend_bucket_name --key $Key *> $null
        }
    }
    return $LASTEXITCODE -eq 0
}

function Invoke-TerraformChecked {
    param([string]$Root, [string[]]$Arguments)
    & terraform "-chdir=$Root" @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform cleanup failed in ${Root}: $($Arguments -join ' ')"
    }
}

function Install-SolutionRoot {
    param([string]$Name)
    $target = Join-Path $WorkDir $Name
    Get-ChildItem -LiteralPath $target -Filter "*.tf" -File -ErrorAction SilentlyContinue |
        Remove-Item -Force
    Get-ChildItem -LiteralPath (Join-Path $labDir "solution/$Name") -Filter "*.tf" -File |
        Copy-Item -Force -Destination $target
}

Install-SolutionRoot "backend-bootstrap"
Install-SolutionRoot "producer"
Install-SolutionRoot "consumer"

$consumer = Join-Path $WorkDir "consumer"
$producer = Join-Path $WorkDir "producer"
$bootstrap = Join-Path $WorkDir "backend-bootstrap"

if (Test-StateObject -Key $runtime.consumer_state_key) {
    Invoke-TerraformChecked -Root $consumer -Arguments @(
        "init", "-reconfigure", "-backend-config=$(Join-Path $WorkDir 'backend-consumer.hcl')", "-input=false", "-no-color"
    )
    Invoke-TerraformChecked -Root $consumer -Arguments @("destroy", "-auto-approve", "-input=false", "-no-color")
}

if (Test-StateObject -Key $runtime.producer_state_key) {
    Invoke-TerraformChecked -Root $producer -Arguments @(
        "init", "-reconfigure", "-backend-config=$(Join-Path $WorkDir 'backend-producer.hcl')", "-input=false", "-no-color"
    )
    Invoke-TerraformChecked -Root $producer -Arguments @("destroy", "-auto-approve", "-input=false", "-no-color")
}
elseif ((Test-Path -LiteralPath (Join-Path $producer "terraform.tfstate")) -and
        (Get-Item -LiteralPath (Join-Path $producer "terraform.tfstate")).Length -gt 0) {
    Remove-Item -Force -LiteralPath (Join-Path $producer "backend.tf")
    Invoke-TerraformChecked -Root $producer -Arguments @("init", "-reconfigure", "-input=false", "-no-color")
    Invoke-TerraformChecked -Root $producer -Arguments @("destroy", "-auto-approve", "-input=false", "-no-color")
}

if (Test-Path -LiteralPath (Join-Path $bootstrap "terraform.tfstate")) {
    Invoke-TerraformChecked -Root $bootstrap -Arguments @("init", "-input=false", "-no-color")
    Invoke-TerraformChecked -Root $bootstrap -Arguments @("destroy", "-auto-approve", "-input=false", "-no-color")
}

Remove-Item -Recurse -Force -LiteralPath $WorkDir
Write-Host "Reset 50-remote-state-automation in order: consumer -> producer -> backend bootstrap"
