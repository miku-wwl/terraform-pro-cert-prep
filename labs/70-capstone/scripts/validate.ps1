param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$network = Join-Path $WorkDir "network"
$app = Join-Path $WorkDir "app"
$fixture = Join-Path $WorkDir ".fixture"
$runId = (Get-Content -Raw -LiteralPath (Join-Path $WorkDir ".tfpro-run-id")).Trim()
$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { "http://localhost:4566" }

function Invoke-Terraform {
    param([string]$Root, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    & terraform "-chdir=$Root" @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "terraform -chdir=$Root $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
    }
}

function Assert-ZeroPlan {
    param([string]$Root, [string[]]$Arguments = @())
    & terraform "-chdir=$Root" plan -detailed-exitcode -input=false -no-color @Arguments | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Expected a zero-change plan in $Root; detailed exit code was $LASTEXITCODE."
    }
}

function Invoke-AwsLocal {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    if (Get-Command awslocal -ErrorAction SilentlyContinue) {
        & awslocal @Arguments
    }
    else {
        & aws --endpoint-url $endpoint --region us-east-1 @Arguments
    }
    if ($LASTEXITCODE -ne 0) { throw "AWS probe failed: $($Arguments -join ' ')" }
}

foreach ($root in @($network, $app)) {
    Invoke-Terraform $root fmt -check -recursive
    Invoke-Terraform $root init -input=false
    Invoke-Terraform $root validate
}

$networkState = @(terraform "-chdir=$network" state list)
if ($LASTEXITCODE -ne 0) { throw "Unable to read network state." }
$appState = @(terraform "-chdir=$app" state list)
if ($LASTEXITCODE -ne 0) { throw "Unable to read application state." }

foreach ($address in @(
        "aws_security_group.application",
        'aws_vpc_security_group_ingress_rule.this["https"]',
        'aws_vpc_security_group_ingress_rule.this["metrics"]'
    )) {
    if ($networkState -notcontains $address) { throw "Missing required network address $address" }
}
if ($networkState -match 'legacy-admin|\["00[0-9]"\]') {
    throw "Network state contains a disabled rule or positional rule address."
}
if ($networkState -match '^module\.application\.') {
    throw "Application resources must not be owned by network state."
}
if ($appState -match '^aws_(security_group|vpc_security_group_ingress_rule)') {
    throw "Network resources must not be owned by application state."
}
foreach ($kind in @("aws_iam_role", "aws_iam_instance_profile", "aws_s3_bucket", "aws_s3_object")) {
    if (-not ($appState -match "^module\.application\.$kind\.")) {
        throw "Application module is missing a managed $kind resource."
    }
}
if ($appState -match "terraform_data\\.placeholder") {
    throw "The starter placeholder must be removed."
}

$fixtureVpc = (terraform "-chdir=$fixture" output -raw central_vpc_id).Trim()
$fixtureSubnet = (terraform "-chdir=$fixture" output -raw central_subnet_id).Trim()
$decoySubnet = (terraform "-chdir=$fixture" output -raw decoy_subnet_id).Trim()
$candidateVpc = (terraform "-chdir=$network" output -raw vpc_id).Trim()
$candidateSubnet = (terraform "-chdir=$network" output -raw subnet_id).Trim()
if ($candidateVpc -ne $fixtureVpc) { throw "The network root did not select the central fixture VPC." }
if ($candidateSubnet -ne $fixtureSubnet -or $candidateSubnet -eq $decoySubnet) {
    throw "The network root selected the decoy or an unexpected subnet."
}

$bucket = "tfpro-capstone-$runId"
Invoke-AwsLocal s3api head-object --bucket $bucket --key deployment/network.json | Out-Null
$managedByTag = (Invoke-AwsLocal s3api get-bucket-tagging --bucket $bucket --query "TagSet[?Key=='managed_by'].Value | [0]" --output text | Out-String).Trim()
if ($managedByTag -ne "terraform") {
    throw "The remote application bucket is missing its Terraform ownership tag."
}

Assert-ZeroPlan $network
Assert-ZeroPlan $network @("-var=rules_file=../rules-reordered.csv")
Assert-ZeroPlan $app

Write-Host "PASS: exact fixture selection, state ownership, remote resources, stable CSV addresses, and zero-change plans verified"
