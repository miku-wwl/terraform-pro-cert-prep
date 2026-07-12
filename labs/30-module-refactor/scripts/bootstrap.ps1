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

if (Test-Path -LiteralPath $BaselineFile) {
  Write-Host "Baseline already exists at $WorkDir; leaving the candidate unchanged."
  exit 0
}

if ((Test-Path -LiteralPath $WorkDir) -and (Get-ChildItem -Force -LiteralPath $WorkDir | Select-Object -First 1)) {
  throw "Refusing to overwrite non-empty work directory: $WorkDir"
}

New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
Copy-Item -Recurse -Force -Path (Join-Path $LabDir 'starter/*') -Destination $WorkDir

terraform "-chdir=$WorkDir" init
if ($LASTEXITCODE -ne 0) { throw 'terraform init failed' }
terraform "-chdir=$WorkDir" apply -auto-approve
if ($LASTEXITCODE -ne 0) { throw 'terraform apply failed' }
terraform "-chdir=$WorkDir" output -json service_file_ids | Set-Content -NoNewline -Encoding utf8 $BaselineFile
if ($LASTEXITCODE -ne 0) { throw 'failed to record baseline IDs' }

Write-Host "Monolith baseline applied in $WorkDir."
Write-Host 'Keep this state and refactor the configuration in place.'

