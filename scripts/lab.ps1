param(
    [Parameter(Position = 0, Mandatory = $true)]
    [ValidateSet("doctor", "list", "setup", "grade", "reset")]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$LabId,

    [switch]$Force
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$LabsRoot = Join-Path $RepoRoot "labs"
$WorkRoot = Join-Path $RepoRoot ".work"

function Import-DotEnv {
    $envFile = Join-Path $RepoRoot ".env"
    if (-not (Test-Path -LiteralPath $envFile)) {
        return
    }

    foreach ($line in Get-Content -LiteralPath $envFile) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith("#") -or $trimmed -notmatch "=") {
            continue
        }
        $name, $value = $trimmed -split "=", 2
        if (-not [Environment]::GetEnvironmentVariable($name.Trim(), "Process")) {
            [Environment]::SetEnvironmentVariable($name.Trim(), $value.Trim(), "Process")
        }
    }
}

function Invoke-Checked {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$ArgumentList = @()
    )

    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) {
        throw "$FilePath failed with exit code $LASTEXITCODE"
    }
}

function Get-LabDirectory {
    param([Parameter(Mandatory = $true)][string]$Id)

    if ($Id -notmatch "^[0-9]{2}-[a-z0-9][a-z0-9-]*$") {
        throw "Invalid lab id '$Id'. Expected NN-lowercase-name."
    }

    $path = Join-Path $LabsRoot $Id
    if (-not (Test-Path -LiteralPath (Join-Path $path "lab.yaml"))) {
        throw "Unknown lab '$Id' or missing lab.yaml."
    }
    return (Resolve-Path -LiteralPath $path).Path
}

function Get-WorkDirectory {
    param([Parameter(Mandatory = $true)][string]$Id)
    return [System.IO.Path]::GetFullPath((Join-Path $WorkRoot $Id))
}

function Assert-SafeWorkDirectory {
    param([Parameter(Mandatory = $true)][string]$Path)

    $separator = [System.IO.Path]::DirectorySeparatorChar
    $workRootFull = [System.IO.Path]::GetFullPath($WorkRoot).TrimEnd($separator) + $separator
    $pathFull = [System.IO.Path]::GetFullPath($Path).TrimEnd($separator) + $separator
    if (-not $pathFull.StartsWith($workRootFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to operate outside .work: $Path"
    }
}

function Get-MetadataValue {
    param(
        [Parameter(Mandatory = $true)][string]$LabDir,
        [Parameter(Mandatory = $true)][string]$Key
    )

    $match = Get-Content -LiteralPath (Join-Path $LabDir "lab.yaml") |
        Select-String -Pattern ("^" + [regex]::Escape($Key) + ":\s*(.+)$") |
        Select-Object -First 1
    if (-not $match) {
        return $null
    }
    return $match.Matches[0].Groups[1].Value.Trim().Trim('"')
}

function Get-RequiredServices {
    param([Parameter(Mandatory = $true)][string]$LabDir)

    $services = [System.Collections.Generic.List[string]]::new()
    $reading = $false
    foreach ($line in Get-Content -LiteralPath (Join-Path $LabDir "lab.yaml")) {
        if ($line -match "^services:\s*\[\s*\]\s*$") {
            return @()
        }
        if ($line -match "^services:\s*$") {
            $reading = $true
            continue
        }
        if ($reading -and $line -match "^\s{2}-\s+([a-z0-9-]+)\s*$") {
            $services.Add($Matches[1])
            continue
        }
        if ($reading -and $line -match "^\S") {
            break
        }
    }
    return $services.ToArray()
}

function Get-LocalStackEndpoint {
    if ($env:LOCALSTACK_ENDPOINT) {
        return $env:LOCALSTACK_ENDPOINT.TrimEnd("/")
    }
    $port = if ($env:LOCALSTACK_PORT) { $env:LOCALSTACK_PORT } else { "4566" }
    return "http://localhost:$port"
}

function Assert-LocalEndpoint {
    param([Parameter(Mandatory = $true)][string]$Endpoint)

    $uri = [Uri]$Endpoint
    $isLoopback = $uri.Host -in @("localhost", "127.0.0.1", "::1")
    if (-not $isLoopback -and $env:TFPRO_ALLOW_NONLOCAL_ENDPOINT -ne "1") {
        throw "Refusing non-loopback LocalStack endpoint '$Endpoint'. Set TFPRO_ALLOW_NONLOCAL_ENDPOINT=1 to opt in."
    }
}

function Test-LocalStack {
    param(
        [string[]]$RequiredServices = @(),
        [switch]$Quiet
    )

    $endpoint = Get-LocalStackEndpoint
    Assert-LocalEndpoint $endpoint
    try {
        $health = Invoke-RestMethod -Uri "$endpoint/_localstack/health" -TimeoutSec 4
    }
    catch {
        if (-not $Quiet) {
            Write-Host "LocalStack is not healthy at $endpoint"
        }
        return $false
    }

    $missing = @()
    foreach ($service in $RequiredServices) {
        $status = $health.services.$service
        if ($status -notin @("available", "running")) {
            $missing += "$service=$status"
        }
    }

    if (-not $Quiet) {
        Write-Host "LocalStack $($health.version) ($($health.edition)) at $endpoint"
        if ($RequiredServices.Count -gt 0) {
            Write-Host "Required services: $($RequiredServices -join ', ')"
        }
    }
    if ($missing.Count -gt 0) {
        if (-not $Quiet) {
            Write-Host "Missing or disabled services: $($missing -join ', ')"
        }
        return $false
    }
    return $true
}

function Set-LabEnvironment {
    param(
        [Parameter(Mandatory = $true)][string]$WorkDir,
        [Parameter(Mandatory = $true)][string]$RunId
    )

    $env:TFPRO_WORK_DIR = $WorkDir
    $env:TFPRO_RUN_ID = $RunId
    $env:LOCALSTACK_ENDPOINT = Get-LocalStackEndpoint
    if (-not $env:AWS_ACCESS_KEY_ID) { $env:AWS_ACCESS_KEY_ID = "test" }
    if (-not $env:AWS_SECRET_ACCESS_KEY) { $env:AWS_SECRET_ACCESS_KEY = "test" }
    if (-not $env:AWS_DEFAULT_REGION) { $env:AWS_DEFAULT_REGION = "us-east-1" }
}

function Invoke-LabScript {
    param(
        [Parameter(Mandatory = $true)][string]$BasePath,
        [Parameter(Mandatory = $true)][string]$Name,
        [string[]]$Arguments = @()
    )

    $psScript = Join-Path $BasePath "$Name.ps1"
    if (Test-Path -LiteralPath $psScript) {
        $pwshArguments = @("-NoProfile", "-File", $psScript) + $Arguments
        Invoke-Checked -FilePath "pwsh" -ArgumentList $pwshArguments
        return $true
    }
    return $false
}

function Read-RunId {
    param([Parameter(Mandatory = $true)][string]$WorkDir)

    $path = Join-Path $WorkDir ".tfpro-run-id"
    if (Test-Path -LiteralPath $path) {
        return (Get-Content -Raw -LiteralPath $path).Trim()
    }
    return "manual"
}

Import-DotEnv

switch ($Command) {
    "doctor" {
        $failed = $false

        if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
            Write-Host "FAIL: terraform is not in PATH"
            $failed = $true
        }
        else {
            $version = terraform version -json | ConvertFrom-Json
            if ($version.terraform_version -notmatch "^1\.6\.") {
                Write-Host "FAIL: Terraform $($version.terraform_version) found; exam track requires 1.6.x (repository pin: 1.6.6)"
                $failed = $true
            }
            else {
                Write-Host "OK: Terraform $($version.terraform_version)"
            }
        }

        if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
            Write-Host "WARN: Docker is not in PATH; an already-running external LocalStack endpoint is required."
        }
        else {
            Write-Host "OK: Docker $(docker version --format '{{.Client.Version}}')"
        }

        if (-not (Get-Command awslocal -ErrorAction SilentlyContinue) -and
            -not (Get-Command aws -ErrorAction SilentlyContinue)) {
            Write-Host "FAIL: AWS CLI or awslocal is required by LocalStack fixtures and black-box graders."
            $failed = $true
        }
        else {
            Write-Host "OK: AWS-compatible CLI found"
        }

        $defaultServices = if ($env:LOCALSTACK_SERVICES) {
            @($env:LOCALSTACK_SERVICES -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        }
        else {
            @("s3", "iam", "sts", "ec2", "dynamodb", "sqs")
        }
        if (-not (Test-LocalStack -RequiredServices $defaultServices)) {
            Write-Host "Run pwsh ./scripts/localstack-up.ps1 or configure an external endpoint with the required services."
            $failed = $true
        }

        if ($failed) { exit 1 }
        Write-Host "Doctor checks passed."
    }

    "list" {
        Get-ChildItem -LiteralPath $LabsRoot -Directory | Sort-Object Name | ForEach-Object {
            $metadata = Join-Path $_.FullName "lab.yaml"
            if (-not (Test-Path -LiteralPath $metadata)) { return }
            $id = Get-MetadataValue $_.FullName "id"
            $title = Get-MetadataValue $_.FullName "title"
            $timebox = Get-MetadataValue $_.FullName "timebox_minutes"
            $runtime = Get-MetadataValue $_.FullName "runtime"
            "{0,-32} {1,3}m  {2,-12} {3}" -f $id, $timebox, $runtime, $title
        }
    }

    "setup" {
        if (-not $LabId) { throw "setup requires a lab id" }
        $labDir = Get-LabDirectory $LabId
        $workDir = Get-WorkDirectory $LabId
        Assert-SafeWorkDirectory $workDir
        if (Test-Path -LiteralPath $workDir) {
            throw "Work directory already exists: $workDir. Reset the lab before setting it up again."
        }

        $services = @(Get-RequiredServices $labDir)
        if ($services.Count -gt 0 -and -not (Test-LocalStack -RequiredServices $services)) {
            throw "LocalStack does not satisfy the services required by $LabId."
        }

        $runId = if ($env:TFPRO_RUN_ID) {
            $env:TFPRO_RUN_ID
        }
        else {
            "{0}-{1}" -f (Get-Date -Format "yyyyMMddHHmmss"), $PID
        }
        Set-LabEnvironment $workDir $runId

        $labScripts = Join-Path $labDir "scripts"
        if (Invoke-LabScript $labScripts "bootstrap" @("-WorkDir", $workDir)) {
            Set-Content -NoNewline -LiteralPath (Join-Path $workDir ".tfpro-run-id") -Value $runId
        }
        else {
            $starter = Join-Path $labDir "starter"
            if (-not (Test-Path -LiteralPath $starter)) {
                throw "Missing starter directory for $LabId."
            }
            New-Item -ItemType Directory -Force -Path $workDir | Out-Null
            Copy-Item -Path (Join-Path $starter "*") -Destination $workDir -Recurse -Force
            $fixtures = Join-Path $labDir "fixtures"
            if (Test-Path -LiteralPath $fixtures) {
                Copy-Item -Recurse -Force -LiteralPath $fixtures -Destination (Join-Path $workDir "fixtures")
            }
            Set-Content -NoNewline -LiteralPath (Join-Path $workDir ".tfpro-run-id") -Value $runId

            [void](Invoke-LabScript $fixtures "bootstrap")

            if ($env:TFPRO_SKIP_INIT -ne "1") {
                Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$workDir", "init", "-input=false")
            }
        }

        Write-Host "Starter workspace created: $workDir"
        Write-Host "Run id: $runId"
    }

    "grade" {
        if (-not $LabId) { throw "grade requires a lab id" }
        $labDir = Get-LabDirectory $LabId
        $workDir = Get-WorkDirectory $LabId
        Assert-SafeWorkDirectory $workDir
        if (-not (Test-Path -LiteralPath $workDir)) {
            throw "Missing work directory. Run setup first."
        }

        $runId = Read-RunId $workDir
        Set-LabEnvironment $workDir $runId

        $labScripts = Join-Path $labDir "scripts"
        if (Invoke-LabScript $labScripts "validate" @("-WorkDir", $workDir)) {
            exit 0
        }

        $tests = Join-Path $labDir "tests"
        if (Invoke-LabScript $tests "grade") {
            exit 0
        }

        Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$workDir", "fmt", "-check", "-recursive")
        Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$workDir", "init", "-backend=false", "-input=false")
        Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$workDir", "validate")
        if (Test-Path -LiteralPath $tests) {
            $localTests = Join-Path $workDir ".tfpro-tests"
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $localTests
            Copy-Item -Recurse -Force -LiteralPath $tests -Destination $localTests
            try {
                Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$workDir", "test", "-test-directory=.tfpro-tests")
            }
            finally {
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $localTests
            }
        }
        Write-Host "PASS: generic configuration and tests passed for $LabId"
    }

    "reset" {
        if (-not $LabId) { throw "reset requires a lab id" }
        $labDir = Get-LabDirectory $LabId
        $workDir = Get-WorkDirectory $LabId
        Assert-SafeWorkDirectory $workDir
        if (-not (Test-Path -LiteralPath $workDir)) {
            Write-Host "Nothing to reset for $LabId."
            exit 0
        }

        if (-not $Force) {
            $answer = Read-Host "Destroy resources and remove only $workDir? [y/N]"
            if ($answer -notin @("y", "Y", "yes", "YES")) {
                Write-Host "Reset cancelled."
                exit 0
            }
        }

        $runId = Read-RunId $workDir
        Set-LabEnvironment $workDir $runId
        $labScripts = Join-Path $labDir "scripts"
        if (Invoke-LabScript $labScripts "reset" @("-WorkDir", $workDir)) {
            exit 0
        }

        $fixtures = Join-Path $labDir "fixtures"
        [void](Invoke-LabScript $fixtures "pre-reset")

        if (Test-Path -LiteralPath (Join-Path $workDir "terraform.tfstate")) {
            Invoke-Checked -FilePath "terraform" -ArgumentList @("-chdir=$workDir", "destroy", "-auto-approve", "-input=false")
        }

        [void](Invoke-LabScript $fixtures "cleanup")
        Remove-Item -Recurse -Force -LiteralPath $workDir
        Write-Host "Reset $LabId. Dependency lock files in starter/solution were not touched."
    }
}
