#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker가 필요합니다. Docker Desktop 또는 Docker Engine을 먼저 설치하세요."
  exit 1
fi

mkdir -p "$HOME/.aws/emulator"

echo "AWS Emulator 이미지를 빌드합니다. 처음에는 시간이 걸릴 수 있습니다."
docker build -t aws-emulator ./docker

if docker ps -a --format '{{.Names}}' | grep -qx 'aws-emulator'; then
  echo "기존 aws-emulator 컨테이너를 제거합니다."
  docker rm -f aws-emulator >/dev/null
fi

echo "AWS Emulator를 127.0.0.1:9297에서 실행합니다."
docker run --rm -d --name aws-emulator \
  --memory=2g --memory-swap=2g \
  -p 127.0.0.1:9297:9297 \
  -p 127.0.0.1:8080:8080 \
  -v "$HOME/.aws/emulator:/home/emulator/.aws/emulator" \
  -e HOME=/home/emulator \
  aws-emulator -p 9297 -b 0.0.0.0 --telemetry off

echo "실행했습니다. 다음 명령으로 현재 셸을 연결하세요."
echo "source ./scripts/env.sh"
echo "./scripts/check.sh"
