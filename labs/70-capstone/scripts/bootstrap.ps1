param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true
$labDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$repoRoot = (Resolve-Path (Join-Path $labDir "../..")).Path
$separator = [System.IO.Path]::DirectorySeparatorChar
$workRoot = [System.IO.Path]::GetFullPath((Join-Path $repoRoot ".work")).TrimEnd($separator) + $separator
$workFull = [System.IO.Path]::GetFullPath($WorkDir)
if (-not ($workFull.TrimEnd($separator) + $separator).StartsWith($workRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to create a capstone workspace outside $workRoot"
}

$runId = if ($env:TFPRO_RUN_ID) { $env:TFPRO_RUN_ID } else { "{0}-{1}" -f (Get-Date -Format "yyyyMMddHHmmss"), $PID }
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT.TrimEnd("/") } else { "http://localhost:4566" }
$endpointUri = [Uri]$endpoint
if ($endpointUri.Host -notin @("localhost", "127.0.0.1", "::1")) {
    throw "The capstone bootstrap accepts only a loopback LocalStack endpoint."
}

New-Item -ItemType Directory -Force -Path $workFull | Out-Null
Copy-Item -Path (Join-Path $labDir "starter/*") -Destination $workFull -Recurse -Force
Copy-Item -LiteralPath (Join-Path $labDir "fixtures/rules.csv") -Destination (Join-Path $workFull "rules.csv")
Copy-Item -LiteralPath (Join-Path $labDir "fixtures/rules-reordered.csv") -Destination (Join-Path $workFull "rules-reordered.csv")

$fixtureDir = Join-Path $workFull ".fixture"
New-Item -ItemType Directory -Force -Path $fixtureDir | Out-Null
Copy-Item -Path (Join-Path $labDir "fixtures/base/*") -Destination $fixtureDir -Recurse -Force

$variables = @{
    run_id              = $runId
    localstack_endpoint = $endpoint
} | ConvertTo-Json
foreach ($root in @($fixtureDir, (Join-Path $workFull "network"), (Join-Path $workFull "app"))) {
    Set-Content -LiteralPath (Join-Path $root "lab.auto.tfvars.json") -Value $variables
}

if (-not $env:AWS_ACCESS_KEY_ID) { $env:AWS_ACCESS_KEY_ID = "test" }
if (-not $env:AWS_SECRET_ACCESS_KEY) { $env:AWS_SECRET_ACCESS_KEY = "test" }
if (-not $env:AWS_DEFAULT_REGION) { $env:AWS_DEFAULT_REGION = "us-east-1" }

try {
    & terraform "-chdir=$fixtureDir" init -input=false
    & terraform "-chdir=$fixtureDir" apply -auto-approve -input=false
    & terraform "-chdir=$(Join-Path $workFull 'network')" init -input=false
    & terraform "-chdir=$(Join-Path $workFull 'app')" init -input=false
}
catch {
    if (Test-Path -LiteralPath (Join-Path $fixtureDir "terraform.tfstate")) {
        & terraform "-chdir=$fixtureDir" destroy -auto-approve -input=false
    }
    Remove-Item -Recurse -Force -LiteralPath $workFull
    throw
}

Write-Host "Created capstone fixtures and starter workspace at $workFull"
Write-Host "The same-named central and decoy subnets are ready for data-source analysis."
