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
$BaselineDir = Join-Path $LabDir 'fixtures/baseline'
$FingerprintFile = Join-Path $WorkDir '.baseline-resource-fingerprint'
$BaselineLockFile = Join-Path $WorkDir '.baseline.terraform.lock.hcl'

function Invoke-Terraform {
  param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

  & terraform @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "terraform $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
  }
}

if (Test-Path -LiteralPath $FingerprintFile) {
  Write-Host "Debugging baseline already exists at $WorkDir; leaving it unchanged."
  exit 0
}

if ((Test-Path -LiteralPath $WorkDir) -and
    (Get-ChildItem -Force -LiteralPath $WorkDir | Select-Object -First 1)) {
  throw "Refusing to overwrite non-empty work directory: $WorkDir"
}

New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
Copy-Item -Recurse -Force -Path (Join-Path $BaselineDir '*') -Destination $WorkDir

Invoke-Terraform "-chdir=$WorkDir" init -input=false
Invoke-Terraform "-chdir=$WorkDir" apply -auto-approve -input=false

$Fingerprint = & terraform "-chdir=$WorkDir" output -raw resource_fingerprint
if ($LASTEXITCODE -ne 0) { throw 'Failed to record the baseline resource fingerprint.' }
Set-Content -NoNewline -Encoding utf8 -LiteralPath $FingerprintFile -Value $Fingerprint

$LockFile = Join-Path $WorkDir '.terraform.lock.hcl'
Copy-Item -Force -LiteralPath $LockFile -Destination $BaselineLockFile

Get-ChildItem -LiteralPath $WorkDir -File -Filter '*.tf' | Remove-Item -Force
Copy-Item -Recurse -Force -Path (Join-Path $LabDir 'starter/*') -Destination $WorkDir

$WorkerManifest = Join-Path $WorkDir 'generated/worker.json'
if (-not (Test-Path -LiteralPath $WorkerManifest)) {
  throw 'Baseline worker manifest was not created.'
}
Remove-Item -Force -LiteralPath $WorkerManifest

$LockText = Get-Content -Raw -LiteralPath $LockFile
$CorruptHash = 'h1:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA='
$CorruptedLock = [regex]::Replace(
  $LockText,
  'h1:[A-Za-z0-9+/=]+',
  $CorruptHash,
  1
)
if ($CorruptedLock -eq $LockText) {
  throw 'No h1 provider checksum was available to corrupt.'
}
Set-Content -NoNewline -Encoding utf8 -LiteralPath $LockFile -Value $CorruptedLock

Write-Host "Broken starter installed over the retained baseline state: $WorkDir"
Write-Host 'Expected first result: terraform init fails. Diagnose one lifecycle layer at a time.'

