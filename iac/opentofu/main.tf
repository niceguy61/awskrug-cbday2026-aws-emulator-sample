terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "bucket_name" {
  type        = string
  default     = "demo-emulator-bucket-001"
  description = "실제 AWS에서는 전 세계적으로 유일한 이름으로 바꾸세요."
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "aws-emulator-demo"
      Environment = "lab"
    }
  }
}

resource "aws_s3_bucket" "demo" {
  bucket = var.bucket_name
}

resource "aws_dynamodb_table" "demo" {
  name         = "demo-notes"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

resource "aws_sqs_queue" "demo" {
  name = "demo-queue"
}

output "bucket_name" {
  value = aws_s3_bucket.demo.bucket
}

output "table_name" {
  value = aws_dynamodb_table.demo.name
}

output "queue_url" {
  value = aws_sqs_queue.demo.id
}
