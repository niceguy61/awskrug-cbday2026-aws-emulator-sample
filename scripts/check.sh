#!/usr/bin/env bash
set -euo pipefail

if [[ "${AWS_ENDPOINT_URL:-}" != "https://127.0.0.1:9297" ]]; then
  echo "AWS_ENDPOINT_URL이 로컬 에뮬레이터를 가리키지 않습니다."
  echo "먼저 실행하세요: source ./scripts/env.sh"
  exit 1
fi

echo "Health check:"
curl --cacert "$HOME/.aws/emulator/9297/ca.pem" https://127.0.0.1:9297/__admin/health
echo

echo "Caller identity:"
aws sts get-caller-identity

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
if [[ "$ACCOUNT_ID" != "000000000000" ]]; then
  echo "중단: 계정 ID가 000000000000이 아닙니다. 실제 AWS를 가리킬 수 있습니다."
  exit 1
fi

echo "확인 완료: 실제 AWS 계정이 아니라 로컬 에뮬레이터입니다."
