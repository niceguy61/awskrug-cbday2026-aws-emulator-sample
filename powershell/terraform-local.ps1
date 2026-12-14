$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
& .\powershell\check.ps1

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
  Write-Host "Terraform is required. Install Terraform first, then run this again."
  exit 1
}

$EmulatorDir = Join-Path $env:USERPROFILE ".aws\emulator\9297"
$env:TF_VAR_target_environment = "local"
$env:TF_VAR_credentials_file = Join-Path $EmulatorDir "emulator_credentials"
$env:TF_VAR_ca_bundle_path = Join-Path $EmulatorDir "ca.pem"
$env:TF_VAR_emulator_endpoint = "https://127.0.0.1:9297"

Set-Location .\iac\terraform-emulator
Write-Host "Target: local AWS Emulator"
Write-Host "State: terraform.local.tfstate"
terraform init
terraform validate
terraform plan -state="terraform.local.tfstate"
Write-Host "Note: SQS queue creation can take about 30 seconds. It is not frozen."
terraform apply -auto-approve -state="terraform.local.tfstate"

Set-Location (Join-Path $PSScriptRoot "..")
Write-Host "Local Terraform apply complete."
Write-Host "Next: .\powershell\run-sample-app-docker.ps1"
