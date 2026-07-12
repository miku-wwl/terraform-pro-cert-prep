param()

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$LabsRoot = Join-Path $RepoRoot "labs"
$requiredMetadata = @(
    "id",
    "title",
    "objectives",
    "difficulty",
    "timebox_minutes",
    "runtime",
    "localstack_support",
    "terraform_version",
    "services",
    "destructive",
    "invariants"
)

function Invoke-Checked {
    param([string]$FilePath, [string[]]$ArgumentList = @())
    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) { throw "$FilePath failed with exit code $LASTEXITCODE" }
}

function Get-MetadataScalar {
    param([string]$Path, [string]$Key)
    $match = Get-Content -LiteralPath $Path |
        Select-String -Pattern ("^" + [regex]::Escape($Key) + ":\s*(.*)$") |
        Select-Object -First 1
    if (-not $match) { return $null }
    return $match.Matches[0].Groups[1].Value.Trim().Trim('"')
}

Push-Location $RepoRoot
$originalTfDataDir = $env:TF_DATA_DIR
$workspaceDrive = Split-Path -Qualifier $RepoRoot
$tempRoot = Join-Path $workspaceDrive "tfpro-check-$PID"
try {
    Invoke-Checked -FilePath "terraform" -ArgumentList @("fmt", "-check", "-recursive")

    $roots = [System.Collections.Generic.List[string]]::new()
    foreach ($lab in Get-ChildItem -LiteralPath $LabsRoot -Directory | Sort-Object Name) {
        $metadata = Join-Path $lab.FullName "lab.yaml"
        if (-not (Test-Path -LiteralPath $metadata)) { continue }

        $content = Get-Content -Raw -LiteralPath $metadata
        foreach ($key in $requiredMetadata) {
            if ($content -notmatch "(?m)^$([regex]::Escape($key)):\s*") {
                throw "$metadata is missing required key '$key'."
            }
        }

        $id = Get-MetadataScalar $metadata "id"
        if ($id -ne $lab.Name) { throw "$metadata id '$id' does not match directory '$($lab.Name)'." }
        if ((Get-MetadataScalar $metadata "terraform_version") -ne "1.6.6") {
            throw "$metadata must pin terraform_version: 1.6.6"
        }
        if ([int](Get-MetadataScalar $metadata "timebox_minutes") -notin @(15, 30, 45, 60, 90)) {
            throw "$metadata timebox_minutes must be one of 15, 30, 45, 60, or 90."
        }
        if ((Get-MetadataScalar $metadata "runtime") -notin @("local", "localstack", "localstack-optional-aws")) {
            throw "$metadata has an unsupported runtime."
        }
        if ((Get-MetadataScalar $metadata "localstack_support") -notin @("required", "optional", "unsupported")) {
            throw "$metadata has an unsupported localstack_support value."
        }
        if ((Get-MetadataScalar $metadata "destructive") -notin @("true", "false")) {
            throw "$metadata destructive must be true or false."
        }
        foreach ($requiredDirectory in @("starter", "solution")) {
            if (-not (Test-Path -LiteralPath (Join-Path $lab.FullName $requiredDirectory) -PathType Container)) {
                throw "$metadata is missing $requiredDirectory/."
            }
        }

        $expectedFailure = (Get-MetadataScalar $metadata "starter_expected_failure") -eq "true"
        Get-ChildItem -LiteralPath $lab.FullName -Recurse -Filter "versions.tf" -File |
            Where-Object {
                $_.FullName -notmatch "[\\/](modules|\.terraform)[\\/]" -and
                -not ($expectedFailure -and $_.FullName.StartsWith((Join-Path $lab.FullName "starter") + [IO.Path]::DirectorySeparatorChar))
            } |
            ForEach-Object { $roots.Add($_.Directory.FullName) }
    }

    $env:TF_DATA_DIR = $tempRoot
    foreach ($root in $roots | Sort-Object -Unique) {
        Write-Host ">>> $root"
        Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$root", "init", "-backend=false", "-input=false")
        Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$root", "validate")
    }
}
finally {
    if ($null -eq $originalTfDataDir) {
        Remove-Item Env:TF_DATA_DIR -ErrorAction SilentlyContinue
    }
    else {
        $env:TF_DATA_DIR = $originalTfDataDir
    }
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $tempRoot
    Pop-Location
}

Write-Host "Static metadata, formatting, and Terraform checks passed."
