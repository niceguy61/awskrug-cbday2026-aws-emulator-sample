# Sample App

A tiny local web app that reads the resources created by Terraform in AWS Emulator.

It shows:

- S3 objects in `demo-emulator-bucket-001`
- DynamoDB notes in `demo-notes`
- SQS messages in `demo-queue`

It can also save text to S3, add a DynamoDB note, and send an SQS message.

## Run on Windows

From the package root, after the emulator is running and Terraform apply has finished:

```powershell
. .\powershell\env.ps1
.\powershell\check.ps1
.\powershell\run-sample-app.ps1
```

Open:

```text
http://127.0.0.1:8080
```

Stop the app with `Ctrl+C` in the PowerShell window.
