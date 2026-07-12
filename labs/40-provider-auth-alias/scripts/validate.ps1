param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$labDir = Split-Path -Parent $PSScriptRoot
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT.TrimEnd("/") } else { "http://localhost:4566" }
$lockfile = Join-Path $WorkDir ".terraform.lock.hcl"

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    elseif (Get-Command aws -ErrorAction SilentlyContinue) {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
    else {
        throw "Install AWS CLI or awslocal to run the live-resource checks."
    }
}

if (-not (Test-Path -LiteralPath $lockfile)) {
    throw "Missing .terraform.lock.hcl; initialize and retain the dependency selection."
}
$lockText = Get-Content -Raw -LiteralPath $lockfile
if ($lockText -notmatch 'registry\.terraform\.io/hashicorp/aws' -or $lockText -notmatch 'version\s*=\s*"5\.100\.0"') {
    throw "The lockfile must select the bounded hashicorp/aws 5.100.0 release."
}

$tfFiles = Get-ChildItem -LiteralPath $WorkDir -Recurse -File -Filter "*.tf" |
    Where-Object { $_.FullName -notmatch '[\\/]\.terraform[\\/]' }
$credentialPattern = '(?im)^\s*(access_key|secret_key|token)\s*=|AKIA[0-9A-Z]{16}'
foreach ($file in $tfFiles) {
    if ((Get-Content -Raw -LiteralPath $file.FullName) -match $credentialPattern) {
        throw "Hard-coded provider credential found in $($file.FullName)."
    }
}

terraform "-chdir=$WorkDir" fmt -check -recursive
terraform "-chdir=$WorkDir" init -backend=false -input=false -lockfile=readonly
terraform "-chdir=$WorkDir" validate

$addresses = @(terraform "-chdir=$WorkDir" state list)
$requiredAddresses = @(
    "module.storage_pair.aws_s3_bucket.primary",
    "module.storage_pair.aws_s3_bucket.recovery"
)
foreach ($address in $requiredAddresses) {
    if ($addresses -notcontains $address) {
        throw "Missing required state address: $address"
    }
}

$state = terraform "-chdir=$WorkDir" state pull | ConvertFrom-Json
$recovery = $state.resources | Where-Object {
    $_.module -eq "module.storage_pair" -and
    $_.type -eq "aws_s3_bucket" -and
    $_.name -eq "recovery"
} | Select-Object -First 1
if (-not $recovery) {
    throw "Recovery bucket is missing from state."
}
if ($recovery.provider -notmatch '\.recovery$') {
    throw "The recovery bucket is not bound to the aliased root provider in state."
}

$regions = terraform "-chdir=$WorkDir" output -json provider_regions | ConvertFrom-Json
if ($regions.primary -ne "us-east-1" -or $regions.recovery -ne "us-west-2") {
    throw "Provider regions must resolve to primary=us-east-1 and recovery=us-west-2."
}

$accounts = terraform "-chdir=$WorkDir" output -json caller_accounts | ConvertFrom-Json
if (-not $accounts.primary -or -not $accounts.recovery) {
    throw "Both provider configurations must return an STS account ID."
}

$buckets = terraform "-chdir=$WorkDir" output -json bucket_names | ConvertFrom-Json
foreach ($role in @("primary", "recovery")) {
    $bucket = $buckets.$role
    Invoke-AwsLocal s3api head-bucket --bucket $bucket | Out-Null
    $tagSet = (Invoke-AwsLocal s3api get-bucket-tagging --bucket $bucket --output json | ConvertFrom-Json).TagSet
    $tags = @{}
    foreach ($tag in $tagSet) { $tags[$tag.Key] = $tag.Value }
    if ($tags.lab -ne "40-provider-auth-alias" -or $tags.role -ne $role) {
        throw "Bucket $bucket is missing the required lab/role tags."
    }
}

$recoveryLocation = (Invoke-AwsLocal s3api get-bucket-location --bucket $buckets.recovery --output json | ConvertFrom-Json).LocationConstraint
if ($recoveryLocation -ne "us-west-2") {
    throw "Recovery bucket must be located in us-west-2, found '$recoveryLocation'."
}

terraform "-chdir=$WorkDir" plan -detailed-exitcode -input=false -no-color | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Final plan must have no changes."
}

$localTests = Join-Path $WorkDir ".tfpro-tests"
Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $localTests
New-Item -ItemType Directory -Force -Path $localTests | Out-Null
Copy-Item -Force -Path (Join-Path $labDir "tests" "*") -Destination $localTests
try {
    terraform "-chdir=$WorkDir" test "-test-directory=.tfpro-tests"
}
finally {
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue -LiteralPath $localTests
}

Write-Host "PASS: provider aliases, environment auth, lockfile, state ownership, and live buckets verified"
