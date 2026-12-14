# Usage: . .\powershell\env.ps1
# Remove real AWS credentials from this PowerShell window and point it to the local emulator.

Remove-Item Env:AWS_ACCESS_KEY_ID -ErrorAction SilentlyContinue
Remove-Item Env:AWS_SECRET_ACCESS_KEY -ErrorAction SilentlyContinue
Remove-Item Env:AWS_SESSION_TOKEN -ErrorAction SilentlyContinue
Remove-Item Env:AWS_PROFILE -ErrorAction SilentlyContinue

$EmulatorDir = Join-Path $env:USERPROFILE ".aws\emulator\9297"
$env:AWS_ENDPOINT_URL = "https://127.0.0.1:9297"
$env:AWS_SHARED_CREDENTIALS_FILE = Join-Path $EmulatorDir "emulator_credentials"
$env:AWS_CONFIG_FILE = Join-Path $EmulatorDir "config"
$env:AWS_CA_BUNDLE = Join-Path $EmulatorDir "ca.pem"
$env:AWS_EC2_METADATA_DISABLED = "true"
$env:AWS_DISABLE_HOST_PREFIX_INJECTION = "true"

Write-Host "AWS_ENDPOINT_URL=$env:AWS_ENDPOINT_URL"
Write-Host "Now run .\powershell\check.ps1 to verify the fake account ID."
