param()

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$mode = if ($env:LOCALSTACK_MODE) { $env:LOCALSTACK_MODE } else { "auto" }

if ($mode -eq "external") {
    Write-Host "External mode: the user-owned LocalStack instance was not touched."
    exit 0
}

Push-Location $RepoRoot
try {
    $ids = @(& docker compose ps -q localstack)
    if ($LASTEXITCODE -ne 0) { throw "docker compose ps failed" }
    if ($ids.Count -eq 0 -or -not $ids[0]) {
        Write-Host "No repository-managed LocalStack container is running."
        exit 0
    }

    $managed = & docker inspect $ids[0] --format '{{ index .Config.Labels "io.tfpro-labs.managed" }}'
    if ($managed -ne "true") {
        throw "Refusing to stop a container without the repository managed label."
    }
    & docker compose down
    if ($LASTEXITCODE -ne 0) { throw "docker compose down failed" }
    Write-Host "Stopped only the repository-managed LocalStack service."
}
finally {
    Pop-Location
}

