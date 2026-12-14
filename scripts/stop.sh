#!/usr/bin/env bash
set -euo pipefail

if docker ps -a --format '{{.Names}}' | grep -qx 'aws-emulator'; then
  docker rm -f aws-emulator
  echo "AWS Emulator를 종료했습니다. 메모리 상태는 사라집니다."
else
  echo "실행 중인 aws-emulator 컨테이너가 없습니다."
fi
