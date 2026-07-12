param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$labDir = Split-Path -Parent $PSScriptRoot
$starterDir = Join-Path $labDir "starter"
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT.TrimEnd("/") } else { "http://localhost:4566" }
$runId = if ($env:TFPRO_RUN_ID) { $env:TFPRO_RUN_ID } else { "manual" }
$safeRunId = ($runId.ToLowerInvariant() -replace "[^a-z0-9-]", "-").Trim("-")
if (-not $safeRunId) { $safeRunId = "manual" }
if ($safeRunId.Length -gt 28) { $safeRunId = $safeRunId.Substring(0, 28).TrimEnd("-") }
$namePrefix = "tfpro-provider-$safeRunId"

New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
Get-ChildItem -Force -LiteralPath $starterDir | ForEach-Object {
    Copy-Item -Recurse -Force -LiteralPath $_.FullName -Destination $WorkDir
}

$vars = @{
    name_prefix                = $namePrefix
    localstack_endpoint        = $endpoint
    recovery_provider_endpoint = $endpoint
    primary_region             = "us-east-1"
    recovery_region            = "us-west-2"
    common_tags                = @{
        managed_by = "terraform"
        lab        = "40-provider-auth-alias"
        run_id     = $runId
    }
} | ConvertTo-Json -Depth 4
Set-Content -LiteralPath (Join-Path $WorkDir "lab.auto.tfvars.json") -Value $vars

if (-not $env:AWS_ACCESS_KEY_ID) { $env:AWS_ACCESS_KEY_ID = "test" }
if (-not $env:AWS_SECRET_ACCESS_KEY) { $env:AWS_SECRET_ACCESS_KEY = "test" }
if (-not $env:AWS_DEFAULT_REGION) { $env:AWS_DEFAULT_REGION = "us-east-1" }

terraform "-chdir=$WorkDir" init -input=false
Write-Host "Prepared broken provider starter in $WorkDir"
Write-Host "First diagnose the module providers mapping; then diagnose the recovery endpoint."
