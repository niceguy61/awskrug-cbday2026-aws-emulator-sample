# CloudFormation 예제

AWS native IaC 예제입니다. CloudFormation은 AWS가 스택 단위로 상태와 배포를 관리합니다.

## 로컬 에뮬레이터에서 검증할 때

IaC 지원과 fidelity는 서비스마다 다릅니다. 작은 스택으로 먼저 검증하고, 막히는 리소스 타입과 오퍼레이션을 기록하세요.

## 실제 AWS 적용 전

- 버킷 이름을 전 세계적으로 유일한 이름으로 바꿉니다.
- change set으로 생성될 리소스를 먼저 읽습니다.
- AWS Budgets와 billing alarm을 확인합니다.
- 스택 삭제 방법과 남은 리소스 확인 방법을 적어 둡니다.

예시 흐름:

```bash
aws cloudformation validate-template --template-body file://template.yaml
aws cloudformation deploy \
  --template-file template.yaml \
  --stack-name aws-emulator-demo \
  --parameter-overrides BucketName=<unique-bucket-name>
aws cloudformation delete-stack --stack-name aws-emulator-demo
```

위 명령은 실제 AWS 적용 단계에서만 사용하세요. 로컬 에뮬레이터 셸인지, 실제 AWS 셸인지 먼저 확인해야 합니다.
