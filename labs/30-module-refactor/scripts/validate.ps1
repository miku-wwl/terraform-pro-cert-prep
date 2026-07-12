param(
  [string]$WorkDir
)

$ErrorActionPreference = 'Stop'
$LabDir = Split-Path -Parent $PSScriptRoot
$RepoRoot = (Resolve-Path (Join-Path $LabDir '../..')).Path
if (-not $WorkDir) {
  $WorkDir = Join-Path $RepoRoot '.work/30-module-refactor'
}
$WorkDir = [System.IO.Path]::GetFullPath($WorkDir)
$BaselineFile = Join-Path $WorkDir '.baseline-service-file-ids.json'
$PlanFile = Join-Path $WorkDir '.grade.tfplan'
$LocalTests = Join-Path $WorkDir '.tfpro-tests'

if (-not (Test-Path -LiteralPath $BaselineFile)) {
  throw 'Missing baseline ID file; run bootstrap first.'
}

terraform "-chdir=$WorkDir" fmt -check -recursive
if ($LASTEXITCODE -ne 0) { throw 'terraform fmt -check failed' }
terraform "-chdir=$WorkDir" init -lockfile=readonly
if ($LASTEXITCODE -ne 0) { throw 'terraform init failed' }
terraform "-chdir=$WorkDir" validate
if ($LASTEXITCODE -ne 0) { throw 'terraform validate failed' }

$StateAddresses = @(terraform "-chdir=$WorkDir" state list)
$ExpectedAddresses = @(
  'module.service_manifests["api"].local_file.this',
  'module.service_manifests["ui"].local_file.this',
  'module.service_manifests["worker"].local_file.this'
)
foreach ($Address in $ExpectedAddresses) {
  if ($StateAddresses -notcontains $Address) { throw "Missing state address: $Address" }
}
if ($StateAddresses -match '^local_file\.(api|ui|worker)$') {
  throw 'A legacy root resource address still exists in state.'
}

$Baseline = Get-Content -Raw -LiteralPath $BaselineFile | ConvertFrom-Json -AsHashtable
$Current = (terraform "-chdir=$WorkDir" output -json service_file_ids) | ConvertFrom-Json -AsHashtable
foreach ($Name in @('api', 'ui', 'worker')) {
  if ($Baseline[$Name] -ne $Current[$Name]) { throw "Resource ID changed for $Name" }
}

terraform "-chdir=$WorkDir" plan -detailed-exitcode "-out=$PlanFile"
$PlanExit = $LASTEXITCODE
if ($PlanExit -ne 0) { throw "Final plan is not empty (exit $PlanExit)." }

Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $LocalTests
Copy-Item -Recurse -Force -LiteralPath (Join-Path $LabDir 'tests') -Destination $LocalTests
try {
  terraform "-chdir=$WorkDir" test "-test-directory=.tfpro-tests"
  if ($LASTEXITCODE -ne 0) { throw 'terraform test failed' }
}
finally {
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $LocalTests
}

Remove-Item -Force -ErrorAction SilentlyContinue $PlanFile
Write-Host 'PASS: module addresses, IDs, v2 contract, and zero-change plan are valid.'
