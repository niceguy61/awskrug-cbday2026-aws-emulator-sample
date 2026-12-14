param(
  [Parameter(Mandatory = $true)]
  [string]$BucketName,

  [Parameter(Mandatory = $true)]
  [string]$AmiId,

  [string]$Region = "us-east-1",
  [string]$Profile = "",
  [switch]$Apply
)

$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

if ($env:AWS_ENDPOINT_URL -eq "https://127.0.0.1:9297") {
  Write-Host "STOP: AWS_ENDPOINT_URL still points to the local emulator."
  Write-Host "Open a new PowerShell window for real AWS, or unset emulator variables first."
  exit 1
}

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
  Write-Host "Terraform is required. Install Terraform first, then run this again."
  exit 1
}

if ($Profile) {
  $env:AWS_PROFILE = $Profile
}

$AccountId = aws sts get-caller-identity --query Account --output text
if ($AccountId -eq "000000000000") {
  Write-Host "STOP: Caller identity is the emulator account 000000000000."
  exit 1
}

Write-Host "Target: real AWS"
Write-Host "Account: $AccountId"
Write-Host "Region: $Region"
Write-Host "State: terraform.aws.tfstate"
Write-Host "Before apply, confirm AWS Budgets/billing alarms, review the plan, and know the destroy command."

$env:TF_VAR_target_environment = "aws"
$env:TF_VAR_aws_region = $Region
$env:TF_VAR_bucket_name = $BucketName
$env:TF_VAR_ec2_ami_id = $AmiId
$env:TF_VAR_enable_nat_gateway = "false"
Remove-Item Env:TF_VAR_credentials_file -ErrorAction SilentlyContinue
Remove-Item Env:TF_VAR_ca_bundle_path -ErrorAction SilentlyContinue
Remove-Item Env:TF_VAR_emulator_endpoint -ErrorAction SilentlyContinue

Set-Location .\iac\terraform-emulator
terraform init
terraform validate
terraform plan -state="terraform.aws.tfstate"

if (-not $Apply) {
  Set-Location (Join-Path $PSScriptRoot "..")
  Write-Host "Plan only. Re-run with -Apply after reviewing the plan and cost gate checklist."
  exit 0
}

$Confirm = Read-Host "Type AWS to apply to real AWS account $AccountId"
if ($Confirm -ne "AWS") {
  Write-Host "Cancelled."
  exit 1
}

terraform apply -state="terraform.aws.tfstate"
Set-Location (Join-Path $PSScriptRoot "..")
Write-Host "Real AWS Terraform apply complete."
Write-Host "Destroy later with terraform destroy -state=terraform.aws.tfstate from iac\terraform-emulator."
