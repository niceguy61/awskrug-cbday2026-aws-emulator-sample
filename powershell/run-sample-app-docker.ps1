$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
& .\powershell\check.ps1

$EmulatorHome = Join-Path $env:USERPROFILE ".aws\emulator"

Write-Host "Building sample app image..."
docker build -t aws-emulator-sample-app .\sample-app

$existing = docker ps -a --format "{{.Names}}" | Where-Object { $_ -eq "aws-emulator-sample-app" }
if ($existing) {
  Write-Host "Removing existing sample app container."
  docker rm -f aws-emulator-sample-app | Out-Null
}

Write-Host "Starting sample app container in the emulator network namespace."
Write-Host "This keeps the endpoint at https://127.0.0.1:9297 so the emulator certificate matches."
docker run --rm -d --name aws-emulator-sample-app `
  --network container:aws-emulator `
  -v "${EmulatorHome}:/home/emulator/.aws/emulator:ro" `
  -e AUTO_SEED=1 `
  -e AUTO_SEED_INTERVAL_SECONDS=5 `
  aws-emulator-sample-app

Write-Host "Waiting for sample app health check..."
for ($i = 0; $i -lt 30; $i++) {
  try {
    $health = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:8080/health" -TimeoutSec 2
    if ($health.StatusCode -eq 200) { break }
  } catch {
    Start-Sleep -Seconds 1
  }
}
Write-Host "Sample app: http://127.0.0.1:8080"
Write-Host "Follow app logs with: docker logs -f aws-emulator-sample-app"
Write-Host "Follow emulator logs with: docker logs -f aws-emulator"
Start-Process "http://127.0.0.1:8080"
docker logs -f aws-emulator-sample-app
