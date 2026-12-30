#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
./scripts/check.sh

BUCKET="demo-emulator-bucket-001"
TABLE="demo-notes"
QUEUE="demo-queue"

echo
echo "== S3 실습 =="
aws s3api create-bucket --bucket "$BUCKET" >/dev/null || true
echo "hello emulator" > hello.txt
aws s3 cp hello.txt "s3://$BUCKET/hello.txt"
aws s3 ls "s3://$BUCKET/"
aws s3 cp "s3://$BUCKET/hello.txt" ./downloaded.txt
cat downloaded.txt

echo
echo "== DynamoDB 실습 =="
aws dynamodb create-table \
  --table-name "$TABLE" \
  --attribute-definitions AttributeName=id,AttributeType=S \
  --key-schema AttributeName=id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST >/dev/null || true

aws dynamodb wait table-exists --table-name "$TABLE"

aws dynamodb put-item \
  --table-name "$TABLE" \
  --item '{"id":{"S":"1"},"title":{"S":"hello emulator"}}'

aws dynamodb get-item \
  --table-name "$TABLE" \
  --key '{"id":{"S":"1"}}'

echo
echo "== 실패 케이스: 너무 짧은 테이블 이름 =="
set +e
aws dynamodb create-table \
  --table-name ab \
  --attribute-definitions AttributeName=id,AttributeType=S \
  --key-schema AttributeName=id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
echo "실패 케이스 종료 코드: $?"
set -e

echo
echo "== SQS 실습 =="
QUEUE_URL="$(aws sqs create-queue --queue-name "$QUEUE" --query QueueUrl --output text)"
echo "QueueUrl: $QUEUE_URL"
aws sqs send-message --queue-url "$QUEUE_URL" --message-body "hello emulator"
aws sqs receive-message --queue-url "$QUEUE_URL"

echo
echo "데모 완료. 정리는 ./scripts/cleanup.sh 를 실행하세요."
