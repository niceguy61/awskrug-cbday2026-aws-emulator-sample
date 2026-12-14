$ErrorActionPreference = "Continue"
Set-Location (Join-Path $PSScriptRoot "..")
& .\powershell\check.ps1
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host ""
Write-Host "== Terraform validate =="
$EmulatorDir = Join-Path $env:USERPROFILE ".aws\emulator\9297"
$env:TF_VAR_target_environment = "local"
$env:TF_VAR_credentials_file = Join-Path $EmulatorDir "emulator_credentials"
$env:TF_VAR_ca_bundle_path = Join-Path $EmulatorDir "ca.pem"
$env:TF_VAR_emulator_endpoint = "https://127.0.0.1:9297"
Push-Location .\iac\terraform-emulator
terraform init -input=false | Out-Null
terraform validate
Pop-Location

Write-Host ""
Write-Host "== S3 =="
aws s3 ls s3://demo-emulator-bucket-001/

Write-Host ""
Write-Host "== DynamoDB =="
aws dynamodb describe-table --table-name demo-notes --query "Table.{Name:TableName,Status:TableStatus,Items:ItemCount}"

Write-Host ""
Write-Host "== SQS =="
aws sqs list-queues

Write-Host ""
Write-Host "== VPC / Subnets / Security Groups / EC2 =="
aws ec2 describe-vpcs --filters Name=tag:Name,Values=demo-vpc --query "Vpcs[].{Name:Tags[?Key=='Name']|[0].Value,Id:VpcId,Cidr:CidrBlock}"
aws ec2 describe-subnets --filters Name=tag:Name,Values=demo-* --query "Subnets[].{Name:Tags[?Key=='Name']|[0].Value,Id:SubnetId,Cidr:CidrBlock,AZ:AvailabilityZone}"
aws ec2 describe-security-groups --filters Name=group-name,Values=demo-* --query "SecurityGroups[].{Name:GroupName,Id:GroupId}"
aws ec2 describe-instances --filters Name=tag:Name,Values=demo-ec2 --query "Reservations[].Instances[].{Id:InstanceId,State:State.Name,Type:InstanceType,PrivateIp:PrivateIpAddress,PublicIp:PublicIpAddress}"

Write-Host ""
Write-Host "== Sample app health =="
foreach ($Url in @("http://127.0.0.1:8080/health", "http://127.0.0.1:18080/health")) {
  try {
    $Health = Invoke-WebRequest -UseBasicParsing -Uri $Url -TimeoutSec 2
    Write-Host "$Url -> $($Health.StatusCode) $($Health.Content.Trim())"
  } catch {
    Write-Host "$Url -> not running"
  }
}

Write-Host ""
Write-Host "Local test complete."
