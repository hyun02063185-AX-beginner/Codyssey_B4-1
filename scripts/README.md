# scripts/

B4-1 환경을 재현하기 위한 스크립트를 두는 디렉터리입니다.

## 현재 파일

| 파일 | 실행 위치 | 역할 |
|---|---|---|
| `prepare-demo.sh` | **Mac** (sudo 불필요) | OrbStack과 제공 Agent 원본을 확인하고 부트스트랩으로 환경을 준비한 뒤 Agent 설치·검증. 기존 설정 복구는 `--repair`로 요청하며, Agent는 실습에서 수동 기동 |
| `demo-agent.sh` | **Mac** (sudo 불필요) | 시연용 Agent `start`·`status`·`stop DEMO_RUN`. `start`에서 나온 식별자로 해당 시연 세션만 종료. [시연 절차](../docs/peer-review.md#step-6-agent-실행) |
| `demo-logrotate.sh` | **Mac** (sudo 불필요) | Machine의 임시 디렉터리에서 테스트 로그를 실제 `logrotate`로 순환해 보관 개수와 오래된 로그 삭제를 시연. 운영 로그·설정·타이머·상태 파일은 사용하지 않음. [시연 절차](../docs/peer-review.md#step-11-logrotate) |
| `bootstrap-orbstack.sh` | **Mac** (sudo 불필요) | Machine 생성(`create`), 지속 상태를 바꾸지 않는 점검(`check`, `--no-run`으로 monitor.sh 시험 실행 생략), 적용(`apply`), 상태 출력(`snapshot`), 설정·Mac 쪽 네트워크 검증(`verify`), 전체(`all`). 기존 Machine 삭제·초기화 기능 없음 |
| `machine-setup.sh` | Machine 안, root | 단계별 `check`/`apply`/`snapshot`. 보통 `bootstrap-orbstack.sh`가 필요한 파일과 함께 전송해 실행 |
| `monitor-cron.sh` | Machine 안, root | `agent-admin` crontab의 `monitor.sh` 매분 작업 `install`/`pause`/`resume`/`remove`/`status` |

`./scripts/prepare-demo.sh --help`에서 원본 경로(`--agent-source`), 대상 Machine(`--machine`), 설정 복구(`--repair`) 옵션을 확인할 수 있습니다. [Quick Start](../README.md#0-quick-start--환경-구축-및-시연-준비) · [복구 자동화](../docs/b4-1-recovery.md) · [cron 관리](../docs/b4-1-cron.md)

## 범위와 원칙

- 구체적인 값은 `config/` 파일과 [요구사항 수행 내역서](../docs/b4-1-final-evidence.md)가 기준입니다. 공식 원문 최종 대조는 Owner 검수 대상입니다.
- 여러 번 실행해도 결과가 같고(idempotent), 단계가 실패하면 그 단계에서 멈춥니다.
- 키 파일이 없으면 `apply`는 실습용 고정 문자열로 `secret.key`를 생성합니다. `verify --ssh-pubkey FILE`은 지정한 공개키를 Machine 기본 사용자에게 등록해 실제 로그인을 시험하며, 개인키는 Mac에 둡니다. 기존 로그와 다른 crontab 항목은 보존합니다.
- 제공 Agent는 사용자가 압축을 푼 원본을 사용합니다. `prepare-demo.sh`는 기록된 SHA-256과 대조한 뒤 `/opt/agent-app/bin/agent-app-linux-x86`에 `root:agent-core 0750`으로 설치합니다. 정상 파일은 그대로 사용하며, 다른 파일 또는 권한 차이는 Owner가 확인할 수 있도록 표시하고 중단합니다. 부트스트랩 `check`의 Agent `[PEND]`는 Agent가 부트스트랩의 검증 범위 밖이라는 뜻입니다. [Agent 실행 기록](../docs/b4-1-agent-runtime.md) · [실습 및 동료평가 안내서](../docs/peer-review.md)
- `verify --wait-cron`은 `trigger=cron`이 있는 로그 줄의 증가량을 셉니다. 새 공식 형식에는 이 필드가 없어 예약 실행을 집계할 수 없습니다. [현재 확인 절차](../README.md#52-복구-절차)
