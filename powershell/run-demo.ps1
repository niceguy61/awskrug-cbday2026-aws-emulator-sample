$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
& .\powershell\check.ps1

$Bucket = "demo-emulator-bucket-001"
$Table = "demo-notes"
$Queue = "demo-queue"

Write-Host ""
Write-Host "== S3 demo =="
aws s3api create-bucket --bucket $Bucket | Out-Null
"hello emulator" | Set-Content -Encoding ascii hello.txt
aws s3 cp hello.txt "s3://$Bucket/hello.txt"
aws s3 ls "s3://$Bucket/"
aws s3 cp "s3://$Bucket/hello.txt" .\downloaded.txt
Get-Content .\downloaded.txt

Write-Host ""
Write-Host "== DynamoDB demo =="
aws dynamodb create-table `
  --table-name $Table `
  --attribute-definitions AttributeName=id,AttributeType=S `
  --key-schema AttributeName=id,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST | Out-Null
aws dynamodb wait table-exists --table-name $Table

aws dynamodb put-item `
  --table-name $Table `
  --item 'id={S=1},title={S=hello emulator}'

aws dynamodb get-item `
  --table-name $Table `
  --key 'id={S=1}'

Write-Host ""
Write-Host "== Failure case: table name is too short =="
aws dynamodb create-table `
  --table-name ab `
  --attribute-definitions AttributeName=id,AttributeType=S `
  --key-schema AttributeName=id,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST
Write-Host "Failure case exit code: $LASTEXITCODE"

Write-Host ""
Write-Host "== SQS demo =="
$QueueUrl = aws sqs create-queue --queue-name $Queue --query QueueUrl --output text
Write-Host "QueueUrl: $QueueUrl"
aws sqs send-message --queue-url $QueueUrl --message-body "hello emulator"
aws sqs receive-message --queue-url $QueueUrl

Write-Host ""
Write-Host "Demo complete. Run .\powershell\cleanup.ps1 to clean up."
