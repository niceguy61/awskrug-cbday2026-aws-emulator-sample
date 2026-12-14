# 사용법: source ./scripts/env.sh
# 현재 셸에서 실제 AWS 자격 증명을 제거하고 로컬 에뮬레이터를 가리킵니다.

unset AWS_ACCESS_KEY_ID
unset AWS_SECRET_ACCESS_KEY
unset AWS_SESSION_TOKEN
unset AWS_PROFILE

export AWS_ENDPOINT_URL="https://127.0.0.1:9297"
export AWS_SHARED_CREDENTIALS_FILE="$HOME/.aws/emulator/9297/emulator_credentials"
export AWS_CONFIG_FILE="$HOME/.aws/emulator/9297/config"
export AWS_CA_BUNDLE="$HOME/.aws/emulator/9297/ca.pem"
export AWS_EC2_METADATA_DISABLED="true"
export AWS_DISABLE_HOST_PREFIX_INJECTION="true"

echo "AWS_ENDPOINT_URL=$AWS_ENDPOINT_URL"
echo "이제 ./scripts/check.sh 로 가짜 계정 ID를 확인하세요."
