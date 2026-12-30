# AWSKRUG CB Day 2026 AWS Emulator Sample

[![한국어](https://img.shields.io/badge/lang-한국어-blue)](README.md)
[![English](https://img.shields.io/badge/lang-English-green)](README.en.md)
[![AWS Emulator](https://img.shields.io/badge/AWS-Emulator-orange)](https://aws.amazon.com/products/developer-tools/emulator)
[![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)](https://developer.hashicorp.com/terraform)
[![Docker](https://img.shields.io/badge/Runtime-Docker-2496ED)](https://www.docker.com/)

This is a sample app and hands-on lab for people who are new to AWS and worried about a surprise bill. It verifies S3, DynamoDB, SQS, VPC, subnets, security groups, and an EC2 record locally with AWS Emulator first, then shows how to switch the same Terraform code to real AWS with safety gates.

## Presentation (Korean)

- [PDF](docs/presentation/aws-emulator-cbday2027.pdf): viewable on GitHub.
- [Interactive HTML](docs/presentation/aws-emulator-cbday2027.html): download it and open it in Chrome. It works offline. Press `→` for the next step and `P` for speaker notes.

## What this sample does

- Runs AWS Emulator locally in Docker on `https://127.0.0.1:9297`.
- Uses Terraform to create local resources:
  - S3 bucket and `hello.txt`
  - DynamoDB table
  - SQS queue
  - VPC, public/private subnets, Internet Gateway, route tables
  - Web/app/db security groups
  - EC2 instance record
- Runs a sample web app that reads those resources through boto3.
- Auto-seeds data every 5 seconds into S3, DynamoDB, and SQS.
- Writes service logs to the terminal, `logs/sample-app.log`, the web UI, and Docker logs when the app runs as a container.

Important limit: in AWS Emulator, EC2/VPC/security groups are control-plane records. No real VM boots, user data does not run, SSH/RDP does not work, and no network traffic flows through the emulated VPC.

## Network architecture

| Area | Resource | Details |
|---|---|---|
| VPC | `demo-vpc` | `10.0.0.0/16`, DNS support and hostnames |
| Public subnets | `demo-public-a`, `demo-public-b` | `10.0.1.0/24`, `10.0.2.0/24`, route to Internet Gateway |
| Private subnets | `demo-private-a`, `demo-private-b` | `10.0.11.0/24`, `10.0.12.0/24`, no Internet route by default |
| Security groups | `demo-web-sg`, `demo-app-sg`, `demo-db-sg` | 80/443 to web, 8080 from web SG to app, 5432 from app SG to db |
| EC2 record | `demo-ec2` | `t3.micro`, public subnet A, web/app security groups |

```mermaid
flowchart TB
  Internet --> IGW[Internet Gateway]
  IGW --> VPC[demo-vpc 10.0.0.0/16]
  VPC --> PubA[public-a 10.0.1.0/24]
  VPC --> PubB[public-b 10.0.2.0/24]
  VPC --> PriA[private-a 10.0.11.0/24]
  VPC --> PriB[private-b 10.0.12.0/24]
  PubA --> EC2[demo-ec2 record<br/>web-sg + app-sg]
  EC2 --> AppSG[demo-app-sg :8080]
  AppSG --> DbSG[demo-db-sg :5432]
  App[Sample app auto-seed] --> S3[S3]
  App --> DDB[DynamoDB]
  App --> SQS[SQS]
```

NAT Gateway is off by default because it is a classic surprise-cost resource on real AWS.

## Quick start on Windows

Requirements: Docker Desktop, AWS CLI v2, Terraform, Python.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\powershell\start.ps1
. .\powershell\env.ps1
.\powershell\check.ps1
.\powershell\terraform-local.ps1
.\powershell\run-sample-app-docker.ps1
```

Open the sample app:

```text
Docker app: http://127.0.0.1:8080
Host app:   http://127.0.0.1:18080
```

Follow logs in another PowerShell window:

```powershell
docker logs -f aws-emulator-sample-app
docker logs -f aws-emulator
```

## Local test

After the emulator and Terraform apply are running:

```powershell
. .\powershell\env.ps1
.\powershell\localtest.ps1
```

The local test checks the emulator account ID, Terraform validation, S3/DynamoDB/SQS resources, VPC/subnet/security-group/EC2 records, and the sample app health endpoint when it is running.

## Switching Terraform between local emulator and real AWS

The Terraform code uses `target_environment` to switch provider settings.

| Target | Endpoint | Credentials | State |
|---|---|---|---|
| `local` | `https://127.0.0.1:9297` | Emulator-generated credentials and CA | `terraform.local.tfstate` |
| `aws` | Real AWS endpoints | Your AWS profile/credentials | `terraform.aws.tfstate` |

Local emulator:

```powershell
. .\powershell\env.ps1
.\powershell\terraform-local.ps1
```

Real AWS plan only, with safety checks:

```powershell
.\powershell\terraform-aws.ps1 -BucketName "<globally-unique-bucket-name>" -AmiId "<real-ami-id>"
```

Real AWS apply only after reviewing the plan, budget alerts, and cleanup plan:

```powershell
.\powershell\terraform-aws.ps1 -BucketName "<globally-unique-bucket-name>" -AmiId "<real-ami-id>" -Apply
```

The real AWS script refuses to run if emulator environment variables are still set or if the caller identity is the emulator account `000000000000`. It also asks you to type `AWS` before apply.

Before real AWS apply:

- Enable AWS Budgets and billing alarms.
- Review the Terraform plan.
- Check cost-bearing resources such as NAT Gateway, load balancers, EC2, and RDS.
- Use a globally unique S3 bucket name and a real AMI ID.
- Know the destroy command before you apply.

Cleanup:

```powershell
.\powershell\terraform-destroy.ps1
.\powershell\stop.ps1
```

## IaC choices

| Category | Tools | Notes |
|---|---|---|
| AWS native | CloudFormation, SAM, CDK | AWS manages stack state/deployment. SAM is serverless-focused. CDK synthesizes CloudFormation. |
| Open source / multi-cloud | OpenTofu, Pulumi | You manage state storage and locking. |
| Source-available | Terraform | HCL and a large provider ecosystem. Current Terraform is BUSL 1.1, so do not call it open source without qualification. |

This repo uses Terraform for the runnable demo and also includes CloudFormation and OpenTofu examples for comparison.

## Official AWS sources

- [AWS Emulator announcement](https://aws.amazon.com/about-aws/whats-new/2026/11/aws-emulator-now-available/)
- [AWS Emulator product page](https://aws.amazon.com/products/developer-tools/emulator)
- [AWS Emulator User Guide](https://docs.aws.amazon.com/emulator/latest/userguide/)
- [Getting started with AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started.html)
- [Pointing your AWS SDK at AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/point-sdk-to-emulator.html)
- [Fidelity in AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/fidelity.html)
- [AWS Budgets and billing alarm setup](https://builder.aws.com/content/3MgrgnkUe5IZSeKMnF4VsQvu5Hi/never-get-a-surprise-aws-bill-set-up-budget-alerts)

## Repository layout

```text
docker/                  AWS Emulator Dockerfile
powershell/              Windows scripts
scripts/                 macOS/Linux scripts
iac/terraform-emulator/  Terraform local/real AWS switching demo
iac/cloudformation/      AWS native IaC example
iac/opentofu/            Open-source IaC example
sample-app/              Python sample app with auto-seed and logs
docs/                    Cost gate checklist and troubleshooting
```
