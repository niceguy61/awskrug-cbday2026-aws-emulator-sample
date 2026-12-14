# Terraform against AWS Emulator

This folder creates the same demo resources with Terraform, but points the AWS provider to the local AWS Emulator instead of real AWS.

Resources:

- S3 bucket: `demo-emulator-bucket-001`
- S3 object: `hello.txt`
- DynamoDB table: `demo-notes`
- SQS queue: `demo-queue`

## Windows flow

From the package root, after starting the emulator:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\powershell\start.ps1
. .\powershell\env.ps1
.\powershell\check.ps1
.\powershell\terraform-apply.ps1
.\powershell\run-sample-app.ps1
```

Then open:

```text
http://127.0.0.1:8080
```

Cleanup while the emulator is still running:

```powershell
.\powershell\terraform-destroy.ps1
.\powershell\stop.ps1
```

## Why provider 5.x is pinned

This demo pins `hashicorp/aws` provider to `~> 5.0`. Provider 5.x reads the emulator endpoint, credentials, config, and CA bundle from the environment in the tested local flow. Some provider 6.x S3 tag reads were reported to hang against the emulator, so the beginner demo avoids that path.

## Important limits

- Terraform state is a local file in this folder.
- If you restart the emulator, its in-memory resources disappear but Terraform state remains. Run destroy before stopping the emulator, or delete the local state files before a fresh demo.
- The emulator is for local verification. IAM, networking, quotas, performance, and some service behaviors must be checked again on real AWS.
- For real AWS, remove the emulator endpoints, use real credentials, configure a remote backend with locking, enable budget alerts, and review the plan before apply.

## VPC, subnet, security group, EC2 record

`network.tf` creates:

- VPC `demo-vpc` with `10.0.0.0/16`
- Public subnets `demo-public-a`, `demo-public-b`
- Private subnets `demo-private-a`, `demo-private-b`
- Internet Gateway and public route table
- Private route table
- Optional NAT Gateway record, disabled by default because NAT Gateway costs money on real AWS
- Security groups `demo-web-sg`, `demo-app-sg`, `demo-db-sg`
- Ingress rules: web 80/443, app 8080 only from web SG, DB 5432 only from app SG
- EC2 instance record `demo-ec2` in the public subnet

In the emulator these are control-plane records only. No real VM boots, user data does not run, SSH/RDP does not work, and no traffic flows through the VPC or security groups.
