$ErrorActionPreference = "Stop"

if ($env:AWS_ENDPOINT_URL -ne "https://127.0.0.1:9297") {
  Write-Host "AWS_ENDPOINT_URL does not point to the local emulator."
  Write-Host "Run this first: . .\powershell\env.ps1"
  exit 1
}

$CaPem = Join-Path $env:USERPROFILE ".aws\emulator\9297\ca.pem"
Write-Host "Health check:"
curl.exe --cacert $CaPem https://127.0.0.1:9297/__admin/health
Write-Host ""

Write-Host "Caller identity:"
aws sts get-caller-identity

$AccountId = aws sts get-caller-identity --query Account --output text
if ($AccountId -ne "000000000000") {
  Write-Host "STOP: Account ID is not 000000000000. This may point to real AWS."
  exit 1
}

Write-Host "OK: This is the local emulator, not a real AWS account."
