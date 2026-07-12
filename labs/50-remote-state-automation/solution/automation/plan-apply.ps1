param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("producer", "consumer")]
    [string]$Root,
    [switch]$Apply
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false

if ($Apply -and $env:TFPRO_APPROVE -ne "apply") {
    throw "Refusing apply: set TFPRO_APPROVE=apply to approve this saved plan."
}

$workspace = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$rootDir = Join-Path $workspace $Root
$backendConfig = Join-Path $workspace "backend-$Root.hcl"
$artifactDir = Join-Path $workspace "artifacts"
$planPath = Join-Path $artifactDir "$Root.tfplan"
$jsonPath = Join-Path $artifactDir "$Root.json"

New-Item -ItemType Directory -Force -Path $artifactDir | Out-Null

& terraform "-chdir=$rootDir" init -reconfigure "-backend-config=$backendConfig" -input=false -no-color
if ($LASTEXITCODE -ne 0) {
    throw "terraform init failed with exit code $LASTEXITCODE"
}

& terraform "-chdir=$rootDir" plan -detailed-exitcode -input=false -no-color "-out=$planPath"
$planExit = $LASTEXITCODE
if ($planExit -notin @(0, 2)) {
    throw "terraform plan failed with exit code $planExit"
}

$planJson = & terraform "-chdir=$rootDir" show -json $planPath
if ($LASTEXITCODE -ne 0) {
    throw "terraform show failed with exit code $LASTEXITCODE"
}
Set-Content -LiteralPath $jsonPath -Value $planJson

if ($Apply) {
    & terraform "-chdir=$rootDir" apply -input=false -no-color $planPath
    if ($LASTEXITCODE -ne 0) {
        throw "terraform apply failed with exit code $LASTEXITCODE"
    }
}

Write-Host "Plan exit code: $planExit"
Write-Host "Saved plan: $planPath"
Write-Host "JSON plan: $jsonPath"
