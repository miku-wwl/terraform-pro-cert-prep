$ErrorActionPreference = "Continue"

$endpoint = if ($env:LOCALSTACK_ENDPOINT) { $env:LOCALSTACK_ENDPOINT } else { "http://localhost:4566" }
$runId = if ($env:TFPRO_RUN_ID) { $env:TFPRO_RUN_ID } else { "manual" }
$bucket = "tfpro-lifecycle-$runId"

if (Get-Command awslocal -ErrorAction SilentlyContinue) {
    & awslocal s3api delete-object --bucket $bucket --key runbooks/bootstrap.txt 2>$null | Out-Null
}
else {
    & aws --endpoint-url $endpoint --region us-east-1 s3api delete-object --bucket $bucket --key runbooks/bootstrap.txt 2>$null | Out-Null
}
