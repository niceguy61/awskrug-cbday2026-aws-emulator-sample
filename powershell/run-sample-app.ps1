$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
& .\powershell\check.ps1

if (Get-Command py -ErrorAction SilentlyContinue) {
  $Python = "py"
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
  $Python = "python"
} else {
  Write-Host "Python is required. Install Python first, then run this again."
  exit 1
}

Write-Host "Checking boto3..."
& $Python -c "import boto3"
if ($LASTEXITCODE -ne 0) {
  Write-Host "Installing boto3 for the sample app..."
  & $Python -m pip install -r .\sample-app\requirements.txt
}

$env:AUTO_SEED = "1"
$env:AUTO_SEED_INTERVAL_SECONDS = "5"
$env:SAMPLE_LOG_FILE = Join-Path (Get-Location) "logs\sample-app.log"
$env:OPEN_BROWSER = "1"
$env:APP_PORT = "18080"

Write-Host "Starting sample app at http://127.0.0.1:18080"
Write-Host "Host mode uses 18080 because Docker already publishes 8080 for container mode."
Write-Host "Auto-seed inserts S3, DynamoDB, and SQS data every 5 seconds."
Write-Host "Service log file: $env:SAMPLE_LOG_FILE"
Write-Host "Press Ctrl+C to stop."
& $Python .\sample-app\app.py
