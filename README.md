# AWSKRUG CB Day 2026 AWS Emulator Sample

[![한국어](https://img.shields.io/badge/lang-한국어-blue)](README.md)
[![English](https://img.shields.io/badge/lang-English-green)](README.en.md)
[![AWS Emulator](https://img.shields.io/badge/AWS-Emulator-orange)](https://aws.amazon.com/products/developer-tools/emulator)
[![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)](https://developer.hashicorp.com/terraform)
[![Docker](https://img.shields.io/badge/Runtime-Docker-2496ED)](https://www.docker.com/)

AWS를 처음 다루는데 비용 폭탄이 걱정되는 사람을 위한 샘플 앱과 실습 랩입니다. AWS Emulator로 로컬에서 먼저 검증하고, 같은 Terraform 코드를 안전장치를 거쳐 실제 AWS로 전환하는 방법까지 보여줍니다.

목표는 단순합니다.

1. 실제 AWS 계정에 만들기 전에 로컬 에뮬레이터에서 S3, DynamoDB, SQS와 VPC·subnet·security group·EC2 record를 검증합니다.
2. 같은 리소스를 IaC 코드로 남깁니다.
3. 검증이 끝나면 예산 알림과 삭제 체크리스트를 확인하고 실제 AWS에 작게 적용할 준비를 마칩니다.

## 발표 자료

- [PDF로 보기](docs/presentation/aws-emulator-cbday2027.pdf): GitHub에서 바로 볼 수 있습니다.
- [인터랙티브 HTML](docs/presentation/aws-emulator-cbday2027.html): 파일을 내려받아 Chrome에서 여세요. 인터넷 없이 동작합니다. `→` 키로 다음 단계, `P` 키로 발표자 노트를 엽니다.

## 무엇을 만드나요?

Terraform 한 번으로 데이터 리소스와 네트워크를 같이 만듭니다.

| 구분 | 리소스 | 내용 |
|---|---|---|
| 데이터 | S3 | `demo-emulator-bucket-001`, `hello.txt`, auto-seed 객체 |
| 데이터 | DynamoDB | `demo-notes`, on-demand, auto-seed 노트 |
| 데이터 | SQS | `demo-queue`, auto-seed 메시지 |
| 네트워크 | VPC | `demo-vpc`, `10.0.0.0/16`, DNS 지원 |
| 네트워크 | Public subnet | `demo-public-a` `10.0.1.0/24`, `demo-public-b` `10.0.2.0/24` |
| 네트워크 | Private subnet | `demo-private-a` `10.0.11.0/24`, `demo-private-b` `10.0.12.0/24` |
| 네트워크 | Internet Gateway / Route table | public subnet은 IGW로 `0.0.0.0/0`, private subnet은 내부 라우팅만 |
| 보안 | Security group | `demo-web-sg` 80/443, `demo-app-sg` web SG에서 8080, `demo-db-sg` app SG에서 5432 |
| 컴퓨트 | EC2 record | `demo-ec2`, `t3.micro`, public subnet A, web/app SG 연결 |

```mermaid
flowchart TB
  Internet --> IGW[Internet Gateway]
  IGW --> VPC[demo-vpc 10.0.0.0/16]
  VPC --> PubA[public-a 10.0.1.0/24]
  VPC --> PubB[public-b 10.0.2.0/24]
  VPC --> PriA[private-a 10.0.11.0/24]
  VPC --> PriB[private-b 10.0.12.0/24]
  PubA --> EC2[demo-ec2 record<br/>web-sg + app-sg]
  EC2 --> AppSG[demo-app-sg :8080]
  AppSG --> DbSG[demo-db-sg :5432]
  App[Sample app auto-seed] --> S3[S3]
  App --> DDB[DynamoDB]
  App --> SQS[SQS]
```

NAT Gateway는 기본값이 꺼져 있습니다. 실제 AWS에서는 시간당 비용이 붙는 대표 리소스라서, 로컬에서는 record로만 확인하고 실제 적용 때는 의도적으로 켜야 합니다.

중요한 한계도 분명히 해둡니다. 에뮬레이터의 VPC·subnet·security group·EC2는 API/control-plane record입니다. 실제 VM 부팅, SSH/RDP, user data 실행, VPC 안 네트워크 트래픽은 검증되지 않습니다.

## 먼저 읽을 안전 규칙

- 이 실습은 로컬 에뮬레이터용입니다. 실제 AWS 자격 증명을 실습 셸에서 제거합니다.
- 리소스 생성 전에 `aws sts get-caller-identity` 결과가 계정 ID `000000000000`인지 확인합니다.
- Docker 포트는 `127.0.0.1:9297:9297`로만 엽니다. 네트워크 전체에 공개하지 않습니다.
- 에뮬레이터 상태는 메모리에만 있습니다. 재시작하면 만든 리소스가 사라집니다.
- 실제 AWS 적용은 이 패키지의 자동 실행 범위가 아닙니다. `docs/real-aws-gate-checklist.md`를 먼저 확인하세요.

## 준비물

- AWS CLI v2
- Docker Desktop 또는 Docker Engine
- Windows 사용자는 PowerShell, macOS/Linux 사용자는 bash

확인:

```bash
aws --version
docker --version
```

## Windows 가장 쉬운 실행 순서

압축을 푼 폴더에서 아래 배치 파일을 순서대로 더블클릭합니다. PowerShell 실행 정책 오류를 피하기 위해 각 배치 파일이 현재 실행에만 Bypass를 적용합니다.

1. `run-start.bat`: 에뮬레이터 이미지 빌드와 실행
2. `run-demo.bat`: 환경 설정, 가짜 계정 확인, S3·DynamoDB·SQS 데모 실행
3. `run-cleanup.bat`: 로컬 리소스 정리
4. `run-stop.bat`: 에뮬레이터 종료

## Windows PowerShell 직접 실행 순서

압축을 푼 최상위 폴더에서 PowerShell을 엽니다. `powershell` 하위 폴더 안에서 실행하지 마세요.

```powershell
# 1. 에뮬레이터 이미지 빌드와 실행
.\powershell\start.ps1

# 2. 현재 PowerShell 창을 에뮬레이터로 향하게 하기
. .\powershell\env.ps1

# 3. 연결 확인: health check와 가짜 계정 ID 확인
.\powershell\check.ps1

# 4. S3, DynamoDB, SQS 데모 실행
.\powershell\run-demo.ps1

# 5. 로컬 리소스 정리
.\powershell\cleanup.ps1

# 6. 에뮬레이터 종료
.\powershell\stop.ps1
```

PowerShell 실행 정책 때문에 “디지털 서명되지 않았습니다” 오류가 나면, 현재 창에서만 임시로 허용한 뒤 다시 실행합니다. 이 설정은 창을 닫으면 사라집니다.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
cd ..
.\powershell\start.ps1
. .\powershell\env.ps1
.\powershell\check.ps1
.\powershell\run-demo.ps1
```

## macOS / Linux 실행 순서

```bash
chmod +x scripts/*.sh

# 1. 에뮬레이터 이미지 빌드와 실행
./scripts/start.sh

# 2. 현재 셸을 에뮬레이터로 향하게 하기
source ./scripts/env.sh

# 3. 연결 확인
./scripts/check.sh

# 4. 데모 실행
./scripts/run-demo.sh

# 5. 정리와 종료
./scripts/cleanup.sh
./scripts/stop.sh
```

Linux에서는 패키지로 직접 설치해 실행할 수도 있지만, 이 패키지는 Windows/macOS/Linux에서 같은 흐름으로 연습할 수 있게 Docker 방식을 기본으로 둡니다.

## 데모에서 만드는 것

| 서비스 | 실습 내용 | 정리 방법 |
|---|---|---|
| S3 | 버킷 생성, 파일 업로드, 목록 조회, 다운로드 | 객체 삭제 후 버킷 삭제 |
| DynamoDB | 테이블 생성, 항목 쓰기, 항목 조회, 잘못된 이름 오류 확인 | 테이블 삭제 |
| SQS | 큐 생성, 메시지 전송, 메시지 수신 | 큐 삭제 |

## IaC 예제

같은 리소스를 두 방식으로 선언했습니다.

- `iac/cloudformation/template.yaml`: AWS native IaC. AWS가 스택 단위로 상태와 배포를 관리합니다.
- `iac/opentofu/main.tf`: 오픈소스·멀티클라우드 IaC. state 저장과 잠금을 사용자가 책임집니다.

구분은 이렇게 기억하면 됩니다.

| 구분 | 도구 | 핵심 |
|---|---|---|
| AWS native | CloudFormation | YAML/JSON 템플릿, AWS가 스택 관리 |
| AWS native | SAM | Lambda/API Gateway 중심 서버리스용 CloudFormation 확장 |
| AWS 전용 프레임워크 | CDK | TypeScript/Python 등으로 쓰고 CloudFormation으로 합성, 프레임워크는 Apache 2.0 |
| 오픈소스 | OpenTofu | MPL 2.0, HCL, 멀티클라우드 |
| source-available | Terraform | BUSL 1.1, HCL, 오픈소스라고 단정하지 않기 |
| 오픈소스 엔진 | Pulumi | Apache 2.0 엔진, 일반 프로그래밍 언어 사용 |

IaC를 에뮬레이터에 붙일 때는 작은 스택으로 먼저 검증하세요. IaC 지원과 fidelity는 서비스마다 다르고, 미구현 오퍼레이션은 501로 실패할 수 있습니다.

## Terraform으로 만들고 샘플 앱으로 보기

가능합니다. Terraform AWS provider의 엔드포인트를 로컬 에뮬레이터로 돌리면, 같은 S3·DynamoDB·SQS를 Terraform으로 만들 수 있습니다. 그 뒤 샘플 앱이 boto3로 같은 리소스를 읽어 브라우저에 보여줍니다.

Windows에서는 에뮬레이터를 켠 뒤 아래 순서로 실행합니다. Terraform과 Python이 필요합니다.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\powershell\start.ps1
. .\powershell\env.ps1
.\powershell\check.ps1
.\powershell\terraform-apply.ps1
.\powershell\run-sample-app.ps1
```

브라우저에서 엽니다. 호스트에서 직접 실행하는 샘플 앱은 Docker가 이미 열어 둔 8080 포트와 충돌하지 않도록 18080을 씁니다. Docker 컨테이너로 실행하는 샘플 앱은 8080을 씁니다.

```text
호스트 실행: http://127.0.0.1:18080
Docker 실행: http://127.0.0.1:8080
```

샘플 앱에서는 S3 객체, DynamoDB 노트, SQS 메시지를 보고, 텍스트 저장·노트 추가·메시지 전송도 해볼 수 있습니다. Terraform 네트워크 예제는 VPC, public/private subnet, Internet Gateway, route table, web/app/db security group, EC2 인스턴스 레코드까지 만듭니다. 단, 에뮬레이터에서는 실제 VM이 부팅되거나 네트워크 트래픽이 흐르지는 않습니다.

샘플 앱은 시작하면 auto-seed가 자동으로 켜집니다. 5초마다 S3 객체, DynamoDB 노트, SQS 메시지를 한 번씩 계속 넣고, 웹 화면의 Service log와 PowerShell 창, `logs/sample-app.log` 파일에 같은 로그를 남깁니다. 화면에서 Start/Stop 버튼으로 자동 삽입을 켜고 끌 수 있습니다.

Docker 로그로 보고 싶으면 샘플 앱도 컨테이너로 실행합니다.

```powershell
.\powershell\run-sample-app-docker.ps1
```

다른 PowerShell 창에서 로그를 봅니다.

```powershell
docker logs -f aws-emulator-sample-app
docker logs -f aws-emulator
```

샘플 앱 컨테이너는 에뮬레이터 컨테이너의 네트워크를 공유합니다. 그래서 앱 안에서도 엔드포인트가 `https://127.0.0.1:9297`로 유지되고, 에뮬레이터 인증서와 이름이 맞습니다. 이를 위해 `start.ps1`은 9297 포트와 함께 8080 포트도 로컬에만 열어 둡니다.

정리는 에뮬레이터를 끄기 전에 합니다.

```powershell
.\powershell\terraform-destroy.ps1
.\powershell\stop.ps1
```

주의할 점은 두 가지입니다. 첫째, 이 데모는 AWS provider 5.x로 고정했습니다. 일부 6.x S3 태그 조회가 에뮬레이터에서 멈출 수 있다는 보고가 있기 때문입니다. 둘째, 에뮬레이터를 재시작하면 메모리 리소스는 사라지지만 Terraform state는 남습니다. 그래서 종료 전에 destroy하거나, 새 데모 전에 로컬 state 파일을 지워야 합니다.


실행 검증 메모: Terraform으로 S3·DynamoDB·SQS를 만들고 샘플 앱에서 조회·추가까지 확인한 흐름이 있습니다. apply 때 SQS 큐 생성이 30초쯤 걸릴 수 있는데 멈춘 게 아닙니다. 앞에서 CLI 데모(`run-demo`)를 먼저 돌렸다면 같은 이름의 버킷·테이블·큐가 이미 있어서 Terraform apply가 충돌할 수 있으니, 그 경우 `cleanup.ps1`을 먼저 실행하고 apply하세요.

## 로컬 테스트

에뮬레이터와 Terraform apply가 끝난 뒤 실행합니다.

```powershell
. .\powershell\env.ps1
.\powershell\localtest.ps1
```

로컬 테스트는 에뮬레이터 계정 ID, Terraform validate, S3·DynamoDB·SQS, VPC·subnet·security group·EC2 record, 샘플 앱 health endpoint를 확인합니다.

## Terraform local / 실제 AWS 스위칭

Terraform 코드는 `target_environment` 변수로 provider 설정을 바꿉니다.

| 대상 | 엔드포인트 | 자격 증명 | State |
|---|---|---|---|
| `local` | `https://127.0.0.1:9297` | 에뮬레이터가 만든 자격 증명과 CA | `terraform.local.tfstate` |
| `aws` | 실제 AWS 엔드포인트 | 사용자의 AWS profile/자격 증명 | `terraform.aws.tfstate` |

로컬 에뮬레이터:

```powershell
. .\powershell\env.ps1
.\powershell\terraform-local.ps1
```

실제 AWS는 기본값이 plan만 실행합니다.

```powershell
.\powershell\terraform-aws.ps1 -BucketName "<globally-unique-bucket-name>" -AmiId "<real-ami-id>"
```

plan, 예산 알림, 삭제 방법을 확인한 뒤에만 apply합니다.

```powershell
.\powershell\terraform-aws.ps1 -BucketName "<globally-unique-bucket-name>" -AmiId "<real-ami-id>" -Apply
```

실제 AWS 스크립트는 에뮬레이터 환경 변수가 남아 있거나 계정 ID가 `000000000000`이면 중단합니다. apply 전에는 `AWS`를 직접 입력해야 합니다.

## AWS 공식 출처

- [AWS Emulator 발표](https://aws.amazon.com/about-aws/whats-new/2026/11/aws-emulator-now-available/)
- [AWS Emulator 제품 페이지](https://aws.amazon.com/products/developer-tools/emulator)
- [AWS Emulator User Guide](https://docs.aws.amazon.com/emulator/latest/userguide/)
- [Getting started with AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started.html)
- [Pointing your AWS SDK at AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/point-sdk-to-emulator.html)
- [Fidelity in AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/fidelity.html)
- [AWS Budgets와 billing alarm 설정](https://builder.aws.com/content/3MgrgnkUe5IZSeKMnF4VsQvu5Hi/never-get-a-surprise-aws-bill-set-up-budget-alerts)

## 실제 AWS로 옮길 때

로컬에서 됐다고 바로 실제 AWS에 크게 배포하지 마세요.

1. AWS Budgets와 billing alarm을 켭니다.
2. IaC 미리보기에서 생성될 리소스를 읽습니다.
3. NAT Gateway, 로드 밸런서, EC2, RDS처럼 시간당 비용이 붙는 리소스를 표시합니다.
4. 작은 범위로 배포하고 짧게 확인합니다.
5. 삭제 명령과 비용 대시보드 확인까지 한 세트로 실행합니다.

자세한 체크리스트는 `docs/real-aws-gate-checklist.md`에 있습니다.

## 폴더 구조

```text
aws-emulator-demo-lab/
  README.md
  docker/Dockerfile
  scripts/              # macOS/Linux bash
  powershell/           # Windows PowerShell
  iac/cloudformation/   # AWS native 예제
  iac/opentofu/         # 오픈소스 IaC 예제
  docs/                 # 실제 AWS 적용 체크리스트, 트러블슈팅, 발표 자료
```
