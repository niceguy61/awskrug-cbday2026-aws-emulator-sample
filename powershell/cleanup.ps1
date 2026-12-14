$ErrorActionPreference = "Continue"
Set-Location (Join-Path $PSScriptRoot "..")
& .\powershell\check.ps1
if ($LASTEXITCODE -ne 0) { exit 1 }

$Bucket = "demo-emulator-bucket-001"
$Table = "demo-notes"
$Queue = "demo-queue"

Write-Host "Cleaning up local emulator resources."
aws s3 rm "s3://$Bucket/hello.txt"
aws s3api delete-bucket --bucket $Bucket
aws dynamodb delete-table --table-name $Table | Out-Null

$QueueUrl = aws sqs get-queue-url --queue-name $Queue --query QueueUrl --output text 2>$null
if ($QueueUrl -and $QueueUrl -ne "None") {
  aws sqs delete-queue --queue-url $QueueUrl
}

Remove-Item hello.txt, downloaded.txt -ErrorAction SilentlyContinue
Write-Host "Cleanup complete."
