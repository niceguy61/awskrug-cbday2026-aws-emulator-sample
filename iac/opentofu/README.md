# OpenTofu 예제

오픈소스·멀티클라우드 IaC 예제입니다. OpenTofu는 MPL 2.0 오픈소스이고 HCL을 사용합니다. Terraform도 같은 HCL 흐름을 쓰지만, 현재 Terraform은 BUSL 1.1 source-available이라 오픈소스라고 단정하지 않습니다.

## 핵심 차이

- CloudFormation: AWS가 스택 단위로 상태와 배포를 관리합니다.
- OpenTofu/Terraform: state 파일을 어디에 저장하고 잠글지 사용자가 책임집니다.
- Pulumi: 일반 프로그래밍 언어로 선언하고, Pulumi Cloud 또는 자체 백엔드로 state를 관리합니다.

## 실제 AWS 적용 전

- 버킷 이름을 전 세계적으로 유일한 이름으로 바꿉니다.
- `tofu plan` 결과를 읽고 생성될 리소스를 확인합니다.
- state 백엔드와 잠금 방식을 정합니다.
- AWS Budgets와 billing alarm을 확인합니다.
- `tofu destroy`로 정리할 수 있는지 미리 확인합니다.

예시 흐름:

```bash
tofu init
tofu plan -var="bucket_name=<unique-bucket-name>"
tofu apply -var="bucket_name=<unique-bucket-name>"
tofu destroy -var="bucket_name=<unique-bucket-name>"
```

위 명령은 실제 AWS 적용 단계에서만 사용하세요. 로컬 에뮬레이터를 향하게 하려면 provider endpoint와 자격 증명 설정을 별도로 검증해야 합니다.
