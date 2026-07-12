param(
  [string]$WorkDir
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$LabDir = Split-Path -Parent $PSScriptRoot
$RepoRoot = (Resolve-Path (Join-Path $LabDir '../..')).Path
$Separator = [System.IO.Path]::DirectorySeparatorChar
$WorkRoot = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot '.work')).TrimEnd($Separator) + $Separator
if (-not $WorkDir) {
  $WorkDir = Join-Path $RepoRoot '.work/60-debugging'
}
$WorkDir = [System.IO.Path]::GetFullPath($WorkDir)
if (-not ($WorkDir.TrimEnd($Separator) + $Separator).StartsWith(
    $WorkRoot,
    [System.StringComparison]::OrdinalIgnoreCase
  )) {
  throw "Refusing to reset a path outside .work: $WorkDir"
}
if (-not (Test-Path -LiteralPath $WorkDir)) {
  Write-Host 'Nothing to reset for 60-debugging.'
  exit 0
}

function Invoke-Terraform {
  param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

  & terraform @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "terraform $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
  }
}

if (Test-Path -LiteralPath (Join-Path $WorkDir 'terraform.tfstate')) {
  Get-ChildItem -LiteralPath $WorkDir -File -Filter '*.tf' | Remove-Item -Force
  Copy-Item -Recurse -Force -Path (Join-Path $LabDir 'solution/*') -Destination $WorkDir

  $BaselineLock = Join-Path $WorkDir '.baseline.terraform.lock.hcl'
  $LockFile = Join-Path $WorkDir '.terraform.lock.hcl'
  if (Test-Path -LiteralPath $BaselineLock) {
    Copy-Item -Force -LiteralPath $BaselineLock -Destination $LockFile
    Invoke-Terraform "-chdir=$WorkDir" init -input=false -lockfile=readonly
  }
  else {
    Remove-Item -Force -ErrorAction SilentlyContinue -LiteralPath $LockFile
    Invoke-Terraform "-chdir=$WorkDir" init -input=false
  }
  Invoke-Terraform "-chdir=$WorkDir" destroy -auto-approve -input=false
}

Remove-Item -Recurse -Force -LiteralPath $WorkDir
Write-Host 'Reset 60-debugging and removed only its work directory.'
