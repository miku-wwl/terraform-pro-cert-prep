param()

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

function Import-DotEnv {
    $envFile = Join-Path $RepoRoot ".env"
    if (-not (Test-Path -LiteralPath $envFile)) { return }
    foreach ($line in Get-Content -LiteralPath $envFile) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith("#") -or $trimmed -notmatch "=") { continue }
        $name, $value = $trimmed -split "=", 2
        if (-not [Environment]::GetEnvironmentVariable($name.Trim(), "Process")) {
            [Environment]::SetEnvironmentVariable($name.Trim(), $value.Trim(), "Process")
        }
    }
}

Import-DotEnv
$mode = if ($env:LOCALSTACK_MODE) { $env:LOCALSTACK_MODE } else { "auto" }
$port = if ($env:LOCALSTACK_PORT) { $env:LOCALSTACK_PORT } else { "4566" }
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT.TrimEnd("/") } else { "http://localhost:$port" }
$timeout = if ($env:LOCALSTACK_START_TIMEOUT) { [int]$env:LOCALSTACK_START_TIMEOUT } else { 60 }
if ($mode -notin @("auto", "managed", "external")) {
    throw "LOCALSTACK_MODE must be auto, managed, or external."
}

$health = $null
try {
    $health = Invoke-RestMethod -Uri "$endpoint/_localstack/health" -TimeoutSec 3
    if ($mode -eq "managed") {
        if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
            throw "Managed mode found a healthy endpoint but cannot verify ownership without Docker."
        }
        Push-Location $RepoRoot
        try {
            $ids = @(& docker compose ps -q localstack)
        }
        finally {
            Pop-Location
        }
        if ($LASTEXITCODE -ne 0 -or $ids.Count -eq 0 -or -not $ids[0]) {
            throw "Managed mode refuses the healthy but externally-owned endpoint $endpoint. Use auto/external or another port."
        }
        $managed = & docker inspect $ids[0] --format '{{ index .Config.Labels "io.tfpro-labs.managed" }}'
        if ($managed -ne "true") {
            throw "Managed mode refuses a container without the repository ownership label."
        }
    }
    Write-Host "Reusing LocalStack $($health.version) ($($health.edition)) at $endpoint"
    exit 0
}
catch {
    if ($health) {
        throw
    }
    if ($mode -eq "external") {
        throw "External LocalStack is not healthy at $endpoint."
    }
}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw "docker is required for managed LocalStack mode."
}

Push-Location $RepoRoot
try {
    & docker compose up -d localstack
    if ($LASTEXITCODE -ne 0) { throw "docker compose up failed" }
}
finally {
    Pop-Location
}

$deadline = (Get-Date).AddSeconds($timeout)
do {
    Start-Sleep -Seconds 2
    try {
        $health = Invoke-RestMethod -Uri "$endpoint/_localstack/health" -TimeoutSec 3
        Write-Host "Started managed LocalStack $($health.version) at $endpoint"
        exit 0
    }
    catch {
    }
} while ((Get-Date) -lt $deadline)

throw "LocalStack did not become healthy within $timeout seconds."
