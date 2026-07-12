param(
  [string]$WorkDir
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$LabDir = Split-Path -Parent $PSScriptRoot
$RepoRoot = (Resolve-Path (Join-Path $LabDir '../..')).Path
if (-not $WorkDir) {
  $WorkDir = Join-Path $RepoRoot '.work/60-debugging'
}
$WorkDir = [System.IO.Path]::GetFullPath($WorkDir)
$FingerprintFile = Join-Path $WorkDir '.baseline-resource-fingerprint'
$PlanFile = Join-Path $WorkDir '.grade.tfplan'
$LocalTests = Join-Path $WorkDir '.tfpro-tests'

function Invoke-Terraform {
  param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

  & terraform @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "terraform $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
  }
}

if (-not (Test-Path -LiteralPath $FingerprintFile)) {
  throw 'Missing baseline fingerprint; run setup instead of starting from a fresh state.'
}

Invoke-Terraform "-chdir=$WorkDir" fmt -check -recursive
Invoke-Terraform "-chdir=$WorkDir" init -input=false -lockfile=readonly
Invoke-Terraform "-chdir=$WorkDir" validate

$StateAddresses = @(& terraform "-chdir=$WorkDir" state list)
if ($LASTEXITCODE -ne 0) { throw 'terraform state list failed.' }
$ExpectedAddresses = @(
  'local_file.manifest["api"]',
  'local_file.manifest["worker"]',
  'terraform_data.catalog'
)
foreach ($Address in $ExpectedAddresses) {
  if ($StateAddresses -notcontains $Address) {
    throw "Missing final state address: $Address"
  }
}
if ($StateAddresses -match '^local_file\.service') {
  throw 'A historical local_file.service address remains in state.'
}

$BaselineFingerprint = (Get-Content -Raw -LiteralPath $FingerprintFile).Trim()
$CurrentFingerprint = (& terraform "-chdir=$WorkDir" output -raw resource_fingerprint).Trim()
if ($LASTEXITCODE -ne 0) { throw 'Failed to read the final resource fingerprint.' }
if ($CurrentFingerprint -ne $BaselineFingerprint) {
  throw 'One or more manifest resource IDs differ from the pre-failure baseline.'
}

$ExpectedPayloads = @{
  'api'    = '{"name":"api","primary_owner":"platform","replicas":2}'
  'worker' = '{"name":"worker","primary_owner":"operations","replicas":1}'
}
foreach ($Name in $ExpectedPayloads.Keys) {
  $ManifestPath = Join-Path $WorkDir "generated/$Name.json"
  if (-not (Test-Path -LiteralPath $ManifestPath)) {
    throw "Drift remains: generated/$Name.json does not exist."
  }
  $Payload = Get-Content -Raw -LiteralPath $ManifestPath
  if ($Payload -ne $ExpectedPayloads[$Name]) {
    throw "Unexpected payload in generated/$Name.json."
  }
}

try {
  & terraform "-chdir=$WorkDir" plan -input=false -detailed-exitcode "-out=$PlanFile"
  $PlanExit = $LASTEXITCODE
  if ($PlanExit -ne 0) {
    throw "Final plan is not empty (detailed exit code $PlanExit)."
  }

  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $LocalTests
  Copy-Item -Recurse -Force -LiteralPath (Join-Path $LabDir 'tests') -Destination $LocalTests
  Invoke-Terraform "-chdir=$WorkDir" test '-test-directory=.tfpro-tests'
}
finally {
  Remove-Item -Force -ErrorAction SilentlyContinue -LiteralPath $PlanFile
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $LocalTests
}

Write-Host 'PASS: provider recovery, state migration, preserved IDs, drift repair, contract tests, and zero-change plan are valid.'

