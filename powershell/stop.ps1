$existing = docker ps -a --format "{{.Names}}" | Where-Object { $_ -eq "aws-emulator" }
if ($existing) {
  docker rm -f aws-emulator
  Write-Host "AWS Emulator stopped. In-memory state is gone."
} else {
  Write-Host "No aws-emulator container is running."
}
