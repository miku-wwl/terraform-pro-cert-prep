param(
    [string[]]$LabId = @(
        "00-hcl-collections",
        "10-lifecycle-import-drift",
        "20-dynamic-validation",
        "30-module-refactor",
        "40-provider-auth-alias",
        "50-remote-state-automation",
        "60-debugging",
        "70-capstone"
    )
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Runner = Join-Path $PSScriptRoot "lab.ps1"

function Invoke-NativeChecked {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$ArgumentList = @()
    )
    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) {
        throw "$FilePath $($ArgumentList -join ' ') failed with exit code $LASTEXITCODE"
    }
}

function Invoke-Terraform {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)][string[]]$ArgumentList
    )
    Invoke-NativeChecked -FilePath "terraform" -ArgumentList (@("-chdir=$Root") + $ArgumentList)
}

function Invoke-Runner {
    param([string]$Command, [string]$Id)
    $arguments = @("-NoProfile", "-File", $Runner, $Command, $Id)
    if ($Command -eq "reset") { $arguments += "-Force" }
    Invoke-NativeChecked -FilePath "pwsh" -ArgumentList $arguments
}

function Copy-TreeContents {
    param([string]$Source, [string]$Destination)
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    foreach ($item in Get-ChildItem -Force -LiteralPath $Source) {
        $target = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-TreeContents -Source $item.FullName -Destination $target
        }
        else {
            Copy-Item -Force -LiteralPath $item.FullName -Destination $target
        }
    }
}

function Overlay-Solution {
    param([string]$Id, [string]$Subdirectory = "")
    $source = Join-Path $RepoRoot "labs/$Id/solution"
    $target = Join-Path $RepoRoot ".work/$Id"
    if ($Subdirectory) {
        $source = Join-Path $source $Subdirectory
        $target = Join-Path $target $Subdirectory
    }
    Copy-TreeContents -Source $source -Destination $target
}

foreach ($id in $LabId) {
    if ($id -notmatch "^[0-9]{2}-[a-z0-9-]+$") {
        throw "Invalid lab id '$id'."
    }

    $work = Join-Path $RepoRoot ".work/$id"
    Write-Host "=== verifying $id ==="
    try {
        Invoke-Runner -Command "setup" -Id $id

        switch ($id) {
            "00-hcl-collections" {
                Overlay-Solution $id
            }

            "10-lifecycle-import-drift" {
                $runtime = Get-Content -Raw -LiteralPath (Join-Path $work "lab.auto.tfvars.json") | ConvertFrom-Json
                Invoke-Terraform $work @("import", "-input=false", "aws_s3_bucket.legacy", $runtime.legacy_bucket_name)
                Invoke-Terraform $work @("import", "-input=false", "aws_iam_role.publisher", $runtime.legacy_role_name)
                Invoke-Terraform $work @(
                    "import",
                    "-input=false",
                    "aws_s3_object.runbook",
                    "$($runtime.legacy_bucket_name)/runbooks/bootstrap.txt"
                )
                Overlay-Solution $id
                Invoke-Terraform $work @("state", "rm", "aws_s3_object.runbook")
                Invoke-Terraform $work @("apply", "-auto-approve", "-input=false")
            }

            "20-dynamic-validation" {
                Overlay-Solution $id
            }

            "30-module-refactor" {
                Overlay-Solution $id
                Invoke-Terraform $work @("init", "-input=false")
                Invoke-Terraform $work @("apply", "-auto-approve", "-input=false")
            }

            "40-provider-auth-alias" {
                Overlay-Solution $id
                Invoke-Terraform $work @("init", "-input=false", "-lockfile=readonly")
                Invoke-Terraform $work @("apply", "-auto-approve", "-input=false")
            }

            "50-remote-state-automation" {
                Overlay-Solution $id
                $bootstrap = Join-Path $work "backend-bootstrap"
                $producer = Join-Path $work "producer"
                $consumer = Join-Path $work "consumer"
                $producerBackend = Join-Path $work "backend-producer.hcl"
                $consumerBackend = Join-Path $work "backend-consumer.hcl"

                Invoke-Terraform $bootstrap @("init", "-input=false", "-lockfile=readonly")
                Invoke-Terraform $bootstrap @("apply", "-auto-approve", "-input=false")

                Remove-Item -Force -LiteralPath (Join-Path $producer "backend.tf")
                Invoke-Terraform $producer @("init", "-reconfigure", "-input=false", "-lockfile=readonly")
                Invoke-Terraform $producer @("apply", "-auto-approve", "-input=false")
                Copy-Item -Force -LiteralPath (Join-Path $RepoRoot "labs/$id/solution/producer/backend.tf") -Destination $producer
                Invoke-Terraform $producer @(
                    "init",
                    "-migrate-state",
                    "-force-copy",
                    "-backend-config=$producerBackend",
                    "-input=false",
                    "-lockfile=readonly"
                )

                Invoke-Terraform $consumer @(
                    "init",
                    "-reconfigure",
                    "-backend-config=$consumerBackend",
                    "-input=false",
                    "-lockfile=readonly"
                )
                $plan = Join-Path $work "consumer-approved.tfplan"
                Invoke-Terraform $consumer @("plan", "-out=$plan", "-input=false")
                Invoke-Terraform $consumer @("apply", "-input=false", $plan)
                Remove-Item -Force -LiteralPath $plan
            }

            "60-debugging" {
                Overlay-Solution $id
                Invoke-Terraform $work @("init", "-input=false", "-lockfile=readonly")
                Invoke-Terraform $work @("apply", "-auto-approve", "-input=false")
            }

            "70-capstone" {
                Overlay-Solution $id "network"
                Overlay-Solution $id "app"
                $network = Join-Path $work "network"
                $app = Join-Path $work "app"
                Invoke-Terraform $network @("init", "-input=false", "-lockfile=readonly")
                Invoke-Terraform $network @("apply", "-auto-approve", "-input=false")
                Invoke-Terraform $app @("init", "-input=false", "-lockfile=readonly")
                Invoke-Terraform $app @("apply", "-auto-approve", "-input=false")
            }

            default {
                throw "No solution verification workflow is defined for $id."
            }
        }

        Invoke-Runner -Command "grade" -Id $id
        Invoke-Runner -Command "reset" -Id $id
        Write-Host "PASS: $id solution workflow"
    }
    finally {
        if (Test-Path -LiteralPath $work) {
            try {
                Invoke-Runner -Command "reset" -Id $id
            }
            catch {
                Write-Warning "Automatic recovery failed for $id; workspace preserved at $work"
            }
        }
    }
}

Write-Host "All requested reference-solution workflows passed."
