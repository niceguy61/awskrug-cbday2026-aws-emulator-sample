$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
  Write-Host "Docker is required. Install and start Docker Desktop first."
  exit 1
}

$EmulatorHome = Join-Path $env:USERPROFILE ".aws\emulator"
New-Item -ItemType Directory -Force $EmulatorHome | Out-Null

Write-Host "Building the AWS Emulator image. The first build may take a while."
docker build -t aws-emulator .\docker

$existing = docker ps -a --format "{{.Names}}" | Where-Object { $_ -eq "aws-emulator" }
if ($existing) {
  Write-Host "Removing the existing aws-emulator container."
  docker rm -f aws-emulator | Out-Null
}

Write-Host "Starting AWS Emulator on 127.0.0.1:9297."
docker run --rm -d --name aws-emulator `
  --memory=2g --memory-swap=2g `
  -p 127.0.0.1:9297:9297 `
  -p 127.0.0.1:8080:8080 `
  -v "${EmulatorHome}:/home/emulator/.aws/emulator" `
  -e HOME=/home/emulator `
  aws-emulator -p 9297 -b 0.0.0.0 --telemetry off

Write-Host "Started. Connect this PowerShell window with:"
Write-Host ". .\powershell\env.ps1"
Write-Host ".\powershell\check.ps1"
