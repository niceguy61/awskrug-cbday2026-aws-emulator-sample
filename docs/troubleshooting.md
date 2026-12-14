# 트러블슈팅

## 요청이 실제 AWS로 갈까 걱정될 때

리소스 생성 명령 전에 아래 두 가지를 확인합니다.

```bash
echo "$AWS_ENDPOINT_URL"
aws sts get-caller-identity
```

엔드포인트가 `https://127.0.0.1:9297`이고 계정 ID가 `000000000000`이어야 합니다.

## 인증서 오류

`AWS_CA_BUNDLE`이 에뮬레이터가 만든 `ca.pem`을 가리키는지 확인합니다.

- macOS/Linux: `~/.aws/emulator/9297/ca.pem`
- Windows: `%USERPROFILE%\.aws\emulator\9297\ca.pem`

## 자격 증명 오류

실제 AWS 자격 증명 환경 변수를 제거했는지 확인합니다.

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_SESSION_TOKEN`
- `AWS_PROFILE`

그리고 `AWS_SHARED_CREDENTIALS_FILE`이 에뮬레이터 자격 증명 파일을 가리켜야 합니다.

## Docker 컨테이너가 바로 종료될 때

- Docker Desktop이 실행 중인지 확인합니다.
- 9297 포트를 다른 프로그램이 쓰고 있는지 확인합니다.
- 메모리 제한 때문에 종료됐는지 `docker logs aws-emulator`로 확인합니다.
- ARM 장비라면 Dockerfile의 `x86_64`를 `aarch64`로 바꿨는지 확인합니다.

## 만든 리소스가 사라졌을 때

에뮬레이터 상태는 메모리에만 있습니다. 컨테이너를 재시작하면 리소스가 사라지는 것이 정상입니다.

## IaC 배포가 로컬에서 막힐 때

무리하게 우회하지 말고 기록합니다.

- 어떤 도구인지: CloudFormation, SAM, CDK, OpenTofu, Terraform, Pulumi
- 어떤 리소스 타입인지
- 어떤 오퍼레이션에서 막혔는지
- 오류 코드가 501인지
- 실제 AWS에서 다시 확인해야 하는 항목은 무엇인지
