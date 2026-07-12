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

if (-not (Test-Path -LiteralPath $WorkDir)) {
  Write-Host "Nothing to reset at $WorkDir."
  exit 0
}

if (Test-Path -LiteralPath (Join-Path $WorkDir 'terraform.tfstate')) {
  terraform "-chdir=$WorkDir" destroy -auto-approve
  if ($LASTEXITCODE -ne 0) { throw 'terraform destroy failed; work directory was preserved' }
}

Remove-Item -Recurse -Force -LiteralPath $WorkDir
Write-Host "Reset $WorkDir."
