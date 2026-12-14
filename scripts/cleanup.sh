#!/usr/bin/env bash
set -uo pipefail

cd "$(dirname "$0")/.."
./scripts/check.sh || exit 1

BUCKET="demo-emulator-bucket-001"
TABLE="demo-notes"
QUEUE="demo-queue"

echo "로컬 에뮬레이터 리소스를 정리합니다."

aws s3 rm "s3://$BUCKET/hello.txt" || true
aws s3api delete-bucket --bucket "$BUCKET" || true
aws dynamodb delete-table --table-name "$TABLE" >/dev/null || true

QUEUE_URL="$(aws sqs get-queue-url --queue-name "$QUEUE" --query QueueUrl --output text 2>/dev/null || true)"
if [[ -n "${QUEUE_URL:-}" && "$QUEUE_URL" != "None" ]]; then
  aws sqs delete-queue --queue-url "$QUEUE_URL" || true
fi

rm -f hello.txt downloaded.txt
echo "정리 완료."
