terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # Provider 5.x is pinned for this emulator demo.
      # Some 6.x S3 tag reads were reported to hang against the emulator.
      version = "~> 5.0"
    }
  }
}

locals {
  is_local = var.target_environment == "local"
}

provider "aws" {
  region = var.aws_region

  shared_credentials_files = local.is_local ? [var.credentials_file] : null
  custom_ca_bundle         = local.is_local ? var.ca_bundle_path : null

  skip_credentials_validation = local.is_local
  skip_metadata_api_check     = local.is_local
  skip_requesting_account_id  = local.is_local
  s3_use_path_style           = local.is_local

  endpoints {
    s3       = local.is_local ? var.emulator_endpoint : null
    dynamodb = local.is_local ? var.emulator_endpoint : null
    sqs      = local.is_local ? var.emulator_endpoint : null
    sts      = local.is_local ? var.emulator_endpoint : null
    ec2      = local.is_local ? var.emulator_endpoint : null
  }

  default_tags {
    tags = {
      Project     = "aws-emulator-demo"
      Environment = var.target_environment
      ManagedBy   = "terraform"
    }
  }
}

resource "aws_s3_bucket" "demo" {
  bucket        = var.bucket_name
  force_destroy = true
}

resource "aws_s3_object" "hello" {
  bucket       = aws_s3_bucket.demo.id
  key          = "hello.txt"
  content      = "hello emulator from terraform\n"
  content_type = "text/plain"
}

resource "aws_dynamodb_table" "demo" {
  name         = var.table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

resource "aws_sqs_queue" "demo" {
  name = var.queue_name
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

output "sample_app_url" {
  value = "http://127.0.0.1:8080"
}
