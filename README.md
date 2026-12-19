# Codyssey B4-1 — Linux 서버 보안 환경 구축 및 모니터링 자동화

제공된 애플리케이션(Agent)을 **안전하게 실행할 수 있는 Ubuntu 서버**를 만들고, 그 서버가 **매분 스스로 상태를 점검하고 기록**하도록 자동화한 코디세이 B4-1 미션 저장소입니다.

이 미션에서 해결한 문제는 세 가지입니다.

- **안전한 실행 환경** — SSH 접근 경로를 좁히고, 방화벽으로 필요한 포트만 열고, 사용자·그룹·ACL로 디렉터리마다 접근할 수 있는 사람을 나눴습니다.
- **상태 점검 자동화** — 직접 작성한 Bash 스크립트 `monitor.sh`가 Agent 프로세스·포트·방화벽·CPU/MEM/DISK를 점검하고, 이 미션에서 등록한 cron 작업이 이를 매분 실행하며, logrotate가 로그 크기를 관리합니다.
- **재현 가능한 실습 환경** — 교육장 Mac은 주기적으로 초기화되므로, 이 저장소가 관리하는 서버 설정(SSH·방화벽·계정·권한·환경변수·`monitor.sh`·cron·logrotate)을 스크립트로 다시 적용할 수 있게 했습니다.

정상 기동한 Agent는 `HEALTHY`(종료 코드 0), 종료한 Agent는 `UNHEALTHY`(종료 코드 1)로 기록됐습니다. cron 매분 실행과 로그 순환 정책은 화면과 실측 출력으로, 새 Machine에서의 재구축은 실측 출력으로 확인했습니다. 기록된 필수 13개 항목의 기술 검증은 모두 PASS이며, 공식 평가 결과와의 구분은 [§7](#7-구현-범위와-한계)에 정리했습니다. 항목별 근거는 [요구사항 수행 내역서](docs/b4-1-final-evidence.md)에 있습니다.

**목차** — [0. Quick Start](#0-quick-start--환경-구축-및-시연-준비) · [1. 전체 구조](#1-전체-시스템-구조) · [2. 핵심 구현](#2-핵심-구현과-설계-의도) · [3. monitor.sh](#3-monitorsh-동작-원리) · [4. 검증 결과](#4-실행-및-검증-결과) · [5. 재현 방법](#5-실행-환경과-재현-방법) · [6. 저장소 구조](#6-저장소-구조) · [7. 범위와 한계](#7-구현-범위와-한계) · [8. 학습·평가 자료](#8-학습-및-동료평가-자료)

## 0. Quick Start — 환경 구축 및 시연 준비

1. Mac에서 OrbStack을 실행합니다.
2. 교육 과정에서 제공한 Agent ZIP을 다운로드하고 압축을 풉니다. 기본 원본 경로는 `~/Downloads/agent-app/agent-app-linux-x86`입니다.
3. GitHub 저장소를 복제합니다.

   ```bash
   git clone https://github.com/hyun02063185-AX-beginner/Codyssey_B4-1.git
   cd Codyssey_B4-1
   ```

4. 저장소에서 준비 스크립트를 실행합니다.

   ```bash
   ./scripts/prepare-demo.sh
   ```

`[DONE] 실습 준비 완료`가 표시되면 `b4-lab`의 환경과 설치된 Agent 파일이 확인된 것입니다. 압축을 다른 곳에 풀었다면 `--agent-source "/경로/agent-app-linux-x86"`를 붙여 실행합니다. 설정에 `[DIFF]`가 나오면 내용을 확인한 뒤 복구할 때만 `--repair`를 붙입니다. 상세 구성과 수동 명령은 [복구 자동화 문서](docs/b4-1-recovery.md)와 [Agent 배포 기록](docs/b4-1-agent-runtime.md#배포)에 있습니다.

### 환경 구축 시 자동 수행하는 작업

`./scripts/prepare-demo.sh`는 새 Machine의 경우 다음 작업을 자동으로 수행합니다. 관련 STEP은 결과를 확인하는 [실습안내서](docs/peer-review.md)의 단계이며, 각 STEP 끝에 미션 스토리 링크가 있습니다.

| 구성 대상 | 자동 수행하는 작업 | 핵심 명령어 | 관련 STEP |
|---|---|---|---|
| Ubuntu | 실습 서버 생성 및 필수 패키지 설치 | `orb create`, `apt-get` | [0](docs/peer-review.md#step-0-linux-서버-준비) |
| SSH | 포트 변경, root 원격 로그인 차단, 서비스 시작 | `sshd`, `systemctl` | [1](docs/peer-review.md#step-1-ssh-원격-접속) |
| 방화벽 | 기본 차단 정책 및 필요한 포트 허용 | `ufw` | [2](docs/peer-review.md#step-2-방화벽) |
| 사용자·그룹 | 사용자 3개, 그룹 2개 생성 및 소속 지정 | `groupadd`, `useradd`, `usermod` | [3](docs/peer-review.md#step-3-사용자와-그룹) |
| sudoers | 운영 계정에 `ufw status` 명령만 관리자 권한으로 허용 | `install`, `visudo` | [8](docs/peer-review.md#step-8-장애와-경고-판정) |
| 디렉터리 | 디렉터리 생성, 소유권 및 ACL 설정 | `install -d`, `setfacl` | [4](docs/peer-review.md#step-4-디렉터리-접근-권한) |
| 환경변수·키 파일 | 실행 환경 설정 파일과 실습용 키 파일 배치 | `install` | [4](docs/peer-review.md#step-4-디렉터리-접근-권한), [5](docs/peer-review.md#step-5-환경변수) |
| Agent | 제공 실행 파일 설치 및 무결성 확인 | `install`, `sha256sum` | [6](docs/peer-review.md#step-6-agent-실행) |
| `monitor.sh` | 모니터링 스크립트 문법 검사, 설치 및 권한 설정 | `bash -n`, `install` | [7](docs/peer-review.md#step-7-모니터링-스크립트) |
| 로그 파일 | 빈 운영 로그 생성 및 권한 설정 | `install` | [9](docs/peer-review.md#step-9-로그-기록) |
| cron | 매분 자동 점검 등록 및 서비스 활성화 | `crontab`, `systemctl` | [10](docs/peer-review.md#step-10-cron) |
| logrotate | 로그 순환 정책 및 검사 일정 설정 | `install`, `systemctl` | [11](docs/peer-review.md#step-11-logrotate) |

- 기존 Machine은 설정 상태를 점검하고, 차이가 있어도 `--repair`를 붙였을 때만 복구합니다.
- 환경 구축이 끝나면 cron을 통한 자동 모니터링이 이미 시작된 상태입니다.
- Agent는 설치만 하며 STEP 6에서 수동으로 실행합니다.
- SSH 사용자 인증용 공개키 등록은 기본 환경 구축에 포함되지 않습니다.
- `secret.key`는 외부 API 인증에 쓰는 실제 비밀키가 아니라 과제용 검증 문자열입니다.

Agent 기동, 정상·장애 상태 확인, cron·로그 시연은 [실습 및 동료평가 안내서](docs/peer-review.md)에서 이어서 진행합니다.

## 1. 전체 시스템 구조

교육장 Mac 위에서 OrbStack이 Ubuntu Linux Machine `b4-lab`을 실행하고, 이 미션의 서버 구성은 모두 그 Machine 안에 있습니다. Machine 내부는 **보안·애플리케이션 실행 구조**와 **모니터링 자동화 구조**로 나뉩니다.

```mermaid
flowchart TB
    REPO["교육장 Mac<br/>GitHub 저장소 · bootstrap"]
    REPO -- "관리 대상 설정 적용 · 점검" --> VM
    subgraph VM["OrbStack Ubuntu Machine · b4-lab"]
        direction LR
        subgraph SEC["보안 · 실행 구조"]
            direction TB
            NET["SSH 20022<br/>UFW 방화벽"] --> AGENT["제공 Agent<br/>:15034 · 수동 실행"]
            BASE["계정 · 그룹 · ACL<br/>환경변수 파일"] -.-> AGENT
        end
        subgraph MON["모니터링 구조"]
            direction TB
            CRON["cron<br/>매분"] --> MS["monitor.sh"] --> LOG["monitor.log"]
            TIMER["logrotate.timer<br/>하루 1회"] --> LOG
        end
        MON -. "점검" .-> SEC
    end
```

실선은 실행·기록, 점선은 설정 제공·점검입니다. `monitor.sh`는 보안·실행 구조가 제공하는 환경변수와 그룹 권한을 사용해 Agent 프로세스·포트와 방화벽 상태를 점검합니다. 그림에서 짚어 둘 관계는 다음과 같습니다.

- **실행 주체가 서로 다릅니다.** 이 미션에서 등록한 cron 작업(`agent-admin` crontab)은 `monitor.sh`만 매분 실행합니다. Agent는 검증할 때 사람이 수동으로 실행했고, logrotate는 Ubuntu 기본 `logrotate.timer`가 하루 한 번 실행합니다.
- **`monitor.sh`는 Agent를 점검할 뿐 시작하거나 멈추지 않습니다.** 점검 대상(제공 Agent)과 점검 주체(직접 작성한 스크립트)는 서로 다른 프로그램입니다.

세부 구조는 뒤에서 나눠 설명합니다. SSH·방화벽은 [§2.1](#21-서버-접근-ssh와-방화벽), 계정·그룹·ACL은 [§2.2](#22-사용자그룹으로-나눈-접근-권한), 환경변수는 [§2.3](#23-환경변수-기반-agent-실행-환경), `monitor.sh`의 처리 흐름은 [§3](#3-monitorsh-동작-원리)에 있습니다.

| 구분 | 구성 요소 |
|---|---|
| 직접 작성 | `bin/monitor.sh`, `scripts/prepare-demo.sh`·`bootstrap-orbstack.sh`·`machine-setup.sh`·`monitor-cron.sh` |
| 환경 설정 | SSH 설정 조각, UFW 규칙, 사용자·그룹, 디렉터리 권한·ACL, sudoers, 환경변수 파일, crontab, logrotate 정책 (`config/`) |
| 제공 프로그램 | Agent 실행 파일 `agent-app-linux-x86` — 수정하지 않고 사용, 저장소에 포함하지 않음 |
| 기존 도구 | OrbStack, OpenSSH, UFW, cron, logrotate |

## 2. 핵심 구현과 설계 의도

### 2.1 서버 접근: SSH와 방화벽

외부에서 서버로 들어오는 길은 SSH(관리용)와 Agent 포트(서비스용) 두 개뿐이어야 합니다.

- **SSH는 22번 대신 20022번 포트**를 쓰고, **root 원격 로그인을 막았습니다**(`PermitRootLogin no`). 관리자 계정을 직접 노리는 접속을 차단하기 위해서입니다. 설정은 기본 파일을 고치지 않고 별도 조각 파일(`sshd_config.d/10-b4-mission.conf`)에 두었고, 포트를 한 곳에서만 관리하도록 `ssh.socket`을 끄고 `ssh.service`를 상시 실행합니다.
- **UFW는 들어오는 연결을 기본 차단**하고 TCP 20022·15034만 허용합니다. 원격 관리 중에 스스로 접속을 끊지 않도록 20022 허용 규칙을 먼저 추가한 뒤 방화벽을 켰습니다.
- 검증: Mac에서 20022 연결 성공, 22·15035 연결 실패([TCP 연결 시험 화면](docs/evidence/screenshots/S1-S2-tcp-connect-2026-11-14.png)). root에 유효한 키를 임시 등록해도 sshd가 `ROOT LOGIN REFUSED`로 거부했습니다([환경 문서 §10](docs/orbstack-environment.md#10-ssh-20022-구성-및-검증-기록)). `ss -tulnp` 출력 원문과 위협 모델은 [SSH·방화벽 문서](docs/b4-1-ssh-firewall.md)에 있습니다.

### 2.2 사용자·그룹으로 나눈 접근 권한

세 사용자를 역할에 따라 두 그룹에 배치하고, 디렉터리 권한은 사용자 개인이 아니라 **그룹** 단위로 부여했습니다. 사람이 바뀌어도 그룹 소속만 조정하면 되기 때문입니다.

```mermaid
flowchart LR
    ADMIN["agent-admin<br/>운영 · cron 실행"] --> CORE["agent-core"]
    DEV["agent-dev<br/>개발"] --> CORE
    ADMIN --> COMMON["agent-common"]
    DEV --> COMMON
    TEST["agent-test<br/>테스트"] --> COMMON
    COMMON -- "읽기 · 쓰기" --> UP["upload_files"]
    CORE -- "읽기 · 쓰기" --> KEY["api_keys"]
    CORE -- "읽기 · 쓰기" --> LOGD["/var/log/agent-app"]
```

계정마다 실제로 파일을 만들고 지워 본 최종 결과입니다([2026-11-14 회귀 기록](docs/evidence/task22-closeout-regression.txt) `## RW matrix`).

| 계정 | upload_files | api_keys | /var/log/agent-app | `monitor.sh` 실행 | sudo |
|---|---|---|---|---|---|
| agent-admin | 읽기·쓰기 | 읽기·쓰기 | 읽기·쓰기 | 가능 (그룹 권한) | `ufw status` 한 명령만 |
| agent-dev | 읽기·쓰기 | 읽기·쓰기 | 읽기·쓰기 | 가능 (소유자) | 없음 |
| agent-test | 읽기·쓰기 | 거부 | 거부 | 거부 | 없음 |

이 결과를 만들기 위해 세 가지 장치를 함께 썼습니다.

- **그룹 권한 `2770`** — 소유자와 그룹만 읽기·쓰기·진입할 수 있고 그 밖의 사용자는 아무것도 할 수 없습니다.
- **setgid(`2770`의 앞자리 2)** — 디렉터리 안에 새로 만든 파일이 만든 사람의 개인 그룹이 아니라 디렉터리의 그룹(`agent-core` 등)을 물려받습니다.
- **기본 ACL** — 사용자의 umask(보통 `022`)가 그룹 쓰기 권한을 지워 버리는 문제를 막아, 새 파일도 그룹 구성원이 계속 수정할 수 있게 합니다.

**최소 권한 sudoers.** `ufw status`는 root만 읽을 수 있는데, 모니터링 계정에 전체 sudo를 주면 방화벽을 끄는 것까지 가능해집니다. 그래서 `agent-admin`에게 **인수까지 정확히 `/usr/sbin/ufw status` 하나**만 비밀번호 없이 허용했습니다. `ufw status verbose`, `ufw disable`, 다른 명령은 모두 거부되는 것을 확인했습니다([config/sudoers-agent-admin-ufw-status](config/sudoers-agent-admin-ufw-status)).

### 2.3 환경변수 기반 Agent 실행 환경

Agent가 요구하는 다섯 개 환경변수(`AGENT_HOME`, `AGENT_PORT`, `AGENT_UPLOAD_DIR`, `AGENT_KEY_PATH`, `AGENT_LOG_DIR`)를 `/etc/default/agent-app` 한 파일에 모았습니다([예시](config/etc-default-agent-app.example)). 셸 초기화 파일에 두지 않은 이유는 실행 경로마다 읽는 파일이 다르기 때문입니다.

- `.bashrc`·`.profile` 같은 **셸 초기화 파일**은 사용자가 대화형 셸이나 로그인 셸을 열 때 읽힙니다.
- **cron**은 이런 파일을 읽지 않고 `HOME`·`LOGNAME`·`SHELL`·기본 `PATH` 정도만 있는 최소 환경에서 명령을 실행합니다. 실제로 cron 환경에 `AGENT_*` 변수가 없다는 것을 확인했습니다.

그래서 Agent 실행 명령과 `monitor.sh`가 모두 이 파일을 **명시적으로 읽도록** 했고, `monitor.sh`는 `PATH`도 직접 고정합니다. 사람이 실행하든 cron이 실행하든 같은 설정을 사용합니다.

제공 Agent는 `agent-admin` 계정으로 실행했고, Boot Sequence 5단계가 모두 `[OK]`인 뒤 `Agent READY`를 출력하고 `0.0.0.0:15034`에서 연결을 기다렸습니다([S5-A 화면](docs/evidence/screenshots/S5-A-agent-boot-2026-11-17.png)).

> **과제 설명과 실제 Agent의 차이.** 과제 설명에는 `AGENT_KEY_PATH`가 키 파일 경로(`…/api_keys/t_secret.key`)로 적혀 있었지만, 제공 Agent는 이 값을 거부하고 **디렉터리** `/opt/agent-app/api_keys`와 그 안의 `secret.key`를 요구했습니다. 실행 파일의 검증 결과를 기준으로 삼았고, 세 차례의 시도 기록은 [수행 내역서 §3](docs/b4-1-final-evidence.md#3-공식-설명과-제공-agent의-차이-증빙으로-보존)에 남겼습니다. 키 파일 내용은 공식 실습 문자열이며 실제 비밀키가 아닙니다.

## 3. `monitor.sh` 동작 원리

`monitor.sh`는 아래 순서로 서버 상태를 점검합니다. 상세 결과는 표준 출력에 쓰고, 점검이 끝나면 로그에 한 줄을 추가한 뒤 종료 코드로 종합 결과를 알립니다(소스: [bin/monitor.sh](bin/monitor.sh)).

```mermaid
flowchart TD
    START{"필수 명령 확인<br/>ss · pgrep · df · awk · date · sleep"}
    START -- "누락" --> E2["MONITOR_ERROR<br/>exit 2 · 로그 기록 없음"]
    START -- "있음" --> ENV{"/etc/default/agent-app<br/>읽기 가능?"}
    ENV -- "아니오" --> E2
    ENV -- "예" --> CFG["환경변수 로드 · 값 검증<br/>monitor.log 쓰기 준비"]
    CFG -- "설정 오류" --> E2
    CFG --> P["A. 프로세스<br/>패턴과 일치하는 Agent PID 찾기"]
    P --> T["B. 포트<br/>0.0.0.0:15034 LISTEN · 소켓 소유 PID 대조"]
    T --> F["C. 방화벽<br/>agent-admin은 sudo -n ufw status"]
    F --> R["D. 자원<br/>CPU · MEM · DISK 임계값 비교"]
    R --> W["로그 쓰기가 가능하면<br/>공식 형식 1줄 추가"]
    W --> V{"판정"}
    V -- "FAIL 또는 PENDING이 있음" --> X1["UNHEALTHY · exit 1"]
    V -- "그 외 ERROR가 있음" --> X2["MONITOR_ERROR · exit 2"]
    V -- "그 외" --> X0["HEALTHY · exit 0<br/>WARNING · UNKNOWN은 허용"]
```

각 점검의 상태가 종합 종료 코드에 어떻게 반영되는지는 아래와 같습니다.

| 판정 | 의미 | 대표 상황 | 종료 코드 |
|---|---|---|---|
| `OK` | 정상 | 프로세스·포트 확인, UFW 활성 | 영향 없음 |
| `WARNING` | 주의가 필요한 상태 | UFW 비활성, 자원 사용률 임계값 초과 | 영향 없음 |
| `UNKNOWN` | 권한 문제로 확인하지 못함 | `ufw status` 권한 거부 | 영향 없음 |
| `FAIL` | 확인된 장애 | Agent 프로세스 없음, 15034 LISTEN 없음, 다른 프로세스가 포트 점유 | **1** |
| `PENDING` | 정상이라고 확인할 수 없음 | 소켓 소유 PID가 보이지 않음, IPv6 와일드카드만 LISTEN | **1** |
| `ERROR` | 점검 도구 자체의 문제 | 설정 누락, 명령 실패, 로그 쓰기 실패 | `FAIL`·`PENDING`이 없으면 **2** |

### 설계 포인트

#### 프로세스·포트·소켓 소유 PID를 함께 확인합니다

프로세스 점검과 포트 점검은 각각 놓치는 경우가 있습니다.

- **프로세스만 보면** Agent가 떠 있어도 포트를 열지 못한 상태를 정상으로 볼 수 있습니다.
- **포트만 보면** 15034를 Agent가 아닌 다른 프로그램이 잡고 있어도 정상으로 볼 수 있습니다.

그래서 `pgrep`으로 찾은 Agent PID 목록과 `ss`가 보여 주는 LISTEN 소켓의 소유 PID를 비교합니다. 실제 Agent는 부모·자식 두 프로세스로 실행되고 소켓은 자식이 소유합니다. 예를 들어 S6-A에서는 Agent PID가 `180046 180047`, 소켓 소유 PID가 `180047`이어서 `OK`였습니다.

| Agent 프로세스 | 15034 LISTEN 주소 | 소켓 소유 PID | PORT 판정 |
|---|---|---|---|
| 찾음 | `0.0.0.0` | Agent PID 중 하나 | `OK` |
| 찾음 | `0.0.0.0` | 다른 프로세스 | `FAIL` |
| 찾음 | `0.0.0.0` | 권한 때문에 보이지 않음 | `PENDING` |
| 무관 | LISTEN 없음, 또는 `127.0.0.1`·특정 주소만 | — | `FAIL` |
| 무관 | `[::]`만 (IPv4 도달 여부 미확인) | — | `PENDING` |
| 못 찾음 | `0.0.0.0` | 비교하지 않음 | `OK`(바인딩만 확인) — PROCESS가 `FAIL`·`PENDING`이므로 종합 exit 1 |

#### 자원 임계값은 반올림 전 값으로 비교합니다

CPU > 20%, MEM > 10%, DISK_USED > 80%이면 `WARNING`입니다. 비교는 엄격한 `>`이므로 정확히 20.0%는 정상이고, 화면에 20.0%로 표시되더라도 실제 값이 20.04%이면 경고합니다.

- CPU: `/proc/stat`을 1초 간격으로 두 번 읽은 차이
- MEM: `/proc/meminfo`의 `MemTotal`과 `MemAvailable`
- DISK: `df`의 사용량과 남은 용량

#### WARNING과 FAIL, 종료 코드의 우선순위

방화벽 비활성이나 자원 사용률 초과(`WARNING`)는 주의 신호이지만 Agent의 동작 여부와는 별개이므로 종료 코드를 바꾸지 않습니다. 반면 프로세스나 포트를 확인하지 못하면(`FAIL`·`PENDING`) 서비스가 동작한다고 말할 수 없으므로 `exit 1`입니다. `pgrep`·`ss` 같은 명령 자체가 실패하면 그 점검은 `ERROR`입니다.

`1`(서비스 이상)은 `2`(점검 도구 이상)보다 우선합니다. 로그 쓰기에 실패했더라도 Agent가 죽어 있다면 더 중요한 사실인 "서비스 장애"를 종료 코드로 알립니다.

#### 터미널 출력과 로그 기록의 역할이 다릅니다

- **표준 출력**에는 항목별 판정 줄과 `SUMMARY`가 나와 원인을 바로 확인할 수 있습니다. 이 미션에서 등록한 cron 작업은 표준 출력과 표준 오류를 버립니다.
- **로그 파일**(`monitor.log`)에는 실행마다 공식 형식 한 줄만 추가되어 PID와 자원 사용률의 추세를 볼 수 있습니다.

```text
[2026-11-18 16:20:45] PID:180047 CPU:4.2% MEM:4.0% DISK_USED:0.2%
[2026-11-18 16:25:33] PID:N/A CPU:0.0% MEM:3.3% DISK_USED:0.2%
```

- `PID:N/A`는 그 실행에서 **Agent PID를 확인하지 못했다**는 뜻입니다. 값을 추측해 채우지 않습니다.
- 로그는 점검이 끝난 뒤 쓸 수 있을 때만 기록합니다. 설정 오류로 점검 전에 끝나거나 쓰기에 실패하면 줄이 추가되지 않습니다.
- 파일은 한 줄을 쓸 때만 열고 바로 닫습니다. 실행 사이에 파일을 열어 두지 않으므로 logrotate가 순환한 뒤에도 다음 실행은 새 활성 로그에 기록합니다.
- `AGENT_KEY_PATH`의 값은 출력과 로그 어디에도 남기지 않습니다.

#### 환경변수는 실행할 때마다 파일에서 읽습니다

cron의 최소 환경에서도 같은 설정을 쓰기 위해 시작할 때 `/etc/default/agent-app`을 직접 로드하고 `PATH`를 고정합니다. 이유는 [§2.3](#23-환경변수-기반-agent-실행-환경)에 있습니다.

## 4. 실행 및 검증 결과

아래 화면은 모두 Owner가 교육장 Mac에서 `b4-lab`을 대상으로 실행하고 촬영한 원본입니다. 전체 화면 20장과 화면별로 증명하는 범위·증명하지 않는 범위는 [화면 증빙 안내](docs/evidence/screenshots/README.md)에 정리했습니다.

### 4.1 Agent 기동과 포트 LISTEN

![S5-B Agent 프로세스와 LISTEN](docs/evidence/screenshots/S5-B-agent-listen-2026-11-17.png)

Agent 프로세스 두 개(`88567`, `88568`)가 실행 중이고, `0.0.0.0:15034` LISTEN 소켓의 소유 PID `88568`이 그중 하나입니다. `monitor.sh`가 포트를 점검할 때 바로 이 관계를 확인합니다.

### 4.2 정상 상태와 장애 상태 비교

같은 `agent-admin` 계정으로 Agent 실행 중에 한 번, Agent를 종료한 뒤에 한 번 `monitor.sh`를 실행했습니다. 이때 운영 로그 대신 임시 로그 파일을 사용했습니다.

| 점검 | Agent 실행 중 (S6-A) | Agent 종료 후 (S6-B) |
|---|---|---|
| PROCESS | `OK` pid=[180046 180047] | `FAIL` 일치하는 프로세스 없음 |
| PORT | `OK` 소유 PID 180047 일치 | `FAIL` 15034 LISTEN 없음 |
| FIREWALL | `OK` ufw active | `OK` ufw active |
| CPU · MEM · DISK | 4.2% · 4.0% · 0.2% `OK` | 0.0% · 3.3% · 0.2% `OK` |
| 로그 기록 | `PID:180047` | `PID:N/A` |
| **결과** | **`HEALTHY` · exit 0** | **`UNHEALTHY` · exit 1** (fail=2) |

터미널 화면은 가로로 길어 위아래로 배치했습니다. 이미지를 누르면 원본 크기로 볼 수 있습니다.

**Agent 실행 중 — S6-A · `HEALTHY` · exit 0**

![S6-A monitor.sh HEALTHY](docs/evidence/screenshots/S6-A-monitor-healthy-2026-11-18.png)

**Agent 종료 후 — S6-B · `UNHEALTHY` · exit 1**

![S6-B monitor.sh UNHEALTHY](docs/evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png)

방화벽과 자원 상태는 Agent 유무와 관계없이 독립적으로 판정되고, 종료 코드는 프로세스·포트 결과에 따라 달라진다는 것을 두 화면에서 확인할 수 있습니다. 방화벽이 꺼졌을 때의 `WARNING`(exit 0 유지)은 운영 Machine의 방화벽을 끄지 않기 위해 별도 테스트 Machine에서 실제 `ufw disable`로 검증했습니다([monitor 기록 작업 19](docs/b4-1-monitor.md#작업-19-ufw-상태-점검과-최소-권한)). 임계값 경계 시험은 [S7 화면](docs/evidence/screenshots/README.md#s7--자원-사용률임계값-2026-11-18)에 있습니다.

### 4.3 cron 매분 자동 실행

![S9 cron 자동 실행](docs/evidence/screenshots/S9-cron-2026-11-18.png)

cron 서비스가 `active`이고, `agent-admin`의 crontab에 매분(`* * * * *`) `monitor.sh`가 등록되어 있으며, 운영 `monitor.log`에 약 1분 간격으로 공식 형식 기록이 쌓이고 있습니다. 화면의 `PID:N/A`는 각 실행에서 Agent PID를 확인하지 못했다는 기록입니다. Agent는 검증할 때만 수동으로 실행하므로([§1](#1-전체-시스템-구조)) 평소 기록에는 `N/A`가 남습니다.

### 4.4 로그 순환 정책

![S10-B logrotate 검증](docs/evidence/screenshots/S10-B-logrotate-verification-2026-11-18.png)

요구사항은 "로그 최대 10MB, 최대 10개"입니다.

- **정책** — 하루 한 번 크기를 검사해 **9 MiB 이상(`size 9M`)이면 순환**하고, 활성 파일 1개와 순환본 최대 9개(`rotate 9`)를 유지합니다.
- **9 MiB를 고른 이유** — 관찰된 하루 증가량(약 90~105 KB)이 유지되고 검사가 매일 실행되면 순환 직전 크기는 최대 약 9.54 MB로 추정됩니다. 이 값이 10,000,000 B와 10 MiB 양쪽보다 작도록 했습니다.
- **한계** — 검사가 하루 한 번이므로 기록량이 늘거나 검사가 지연되면 10 MB를 넘을 수 있습니다.

S10-B에는 11월 17일과 18일 자정 직후의 `logrotate.service` 성공 기록과 `logrotate -d`가 운영 로그를 임계값 미만으로 판단한 결과가 있습니다. 크기 경계와 10개 유지, 순환 3회 동안 기록 30줄 보존은 테스트 Machine에서 확인했습니다. [로그 순환 기록](docs/b4-1-log-rotation.md) · [S10-A 정책 화면](docs/evidence/screenshots/S10-A-logrotate-config-2026-11-18.png)

## 5. 실행 환경과 재현 방법

### 5.1 왜 OrbStack Linux Machine인가

교육장 Mac에서는 `sudo`를 쓸 수 없고 Mac 자체가 주기적으로 초기화됩니다. 그래서 Mac에는 아무 설정도 하지 않고, OrbStack으로 띄운 Ubuntu Linux Machine 안에서만 root 권한 작업을 합니다. Docker 컨테이너는 보통 systemd가 없고 재생성하면 상태가 사라지므로, sshd·UFW·cron·사용자 권한처럼 **오래 실행되는 서버의 운영 설정**을 실습하기에는 시스템 전체를 가진 Linux Machine이 맞다고 판단했습니다([환경 문서 §3](docs/orbstack-environment.md#3-docker-container-vs-linux-machine)).

Mac이 초기화되면 Machine도 사라질 수 있으므로, 관리 대상 설정의 원본은 이 GitHub 저장소입니다. 손으로 먼저 설정·검증한 내용을 `scripts/bootstrap-orbstack.sh`로 옮겼고, 새 Machine(`b4-recovery-test`)에서 실행해 `b4-lab`과 같은 상태가 재현되는 것을 확인했습니다. 두 번 실행해도 결과가 같고(`changed=0`), 기존 로그·다른 crontab 항목은 지우지 않습니다.

### 5.2 복구 절차

통합 준비 명령은 [Quick Start](#0-quick-start--환경-구축-및-시연-준비)에 있습니다. `prepare-demo.sh`는 환경 구축과 설정 점검에 `bootstrap-orbstack.sh`를 사용하고 제공 Agent의 설치 상태를 별도로 검증합니다. 아래는 부트스트랩의 상세 동작입니다.

- `check --no-run`은 점검 파일을 임시로 전송하고 정리하며 지속 설정을 바꾸지 않습니다. `apply`는 차이가 있는 단계만 적용하고 실패한 단계에서 멈춥니다. 기존 B4-1 데이터가 있는 Machine에는 `--allow-existing`이 필요합니다.
- SSH 설정을 바꿀 때는 서비스를 재시작하기 전에 `sshd -t`·`sshd -T`로 먼저 검증하고, 충돌이 있으면 원래 설정으로 되돌린 채 멈춥니다.
- 다른 이름의 Machine은 `--machine NAME`으로 지정합니다. 기존 Machine을 삭제하거나 초기화하는 기능은 없습니다.
- `verify`는 임시 로그로 `monitor.sh`를 시험하고 Mac에서 SSH 배너와 UFW 허용·차단을 확인합니다. Agent가 꺼져 있으면 `monitor.sh`의 `exit 1`은 예상된 장애 감지로 처리합니다.
- `apply`는 `secret.key`가 없으면 실습용 고정 문자열로 생성합니다. Mac의 SSH 키와 이전 Machine의 `monitor.log` 이력은 별도로 준비합니다.
- `verify --wait-cron`은 예전 상세 로그의 `trigger=cron` 줄만 세므로 현재 공식 형식의 예약 실행을 집계하지 못합니다. 수동 점검과 로그 순환이 없는 구간에서 crontab 설정, `monitor.log`의 줄 수 증가, 최근 기록 시각을 함께 확인합니다. [Cron 상세 검증 명령](docs/peer-review-details.md#6-cron과-로그-관리)

상세 절차와 재구축 검증 결과는 [복구 자동화 문서](docs/b4-1-recovery.md)에 있습니다.

## 6. 저장소 구조

```text
Codyssey_B4-1/
├── bin/
│   └── monitor.sh                   # 점검 스크립트 원본 → /opt/agent-app/bin/monitor.sh (agent-dev:agent-core 0750)
├── config/                          # Machine에 설치되는 설정 원본 (비밀정보 없음)
│   ├── sshd-b4-mission.conf         # Port 20022, PermitRootLogin no
│   ├── sudoers-agent-admin-ufw-status
│   ├── etc-default-agent-app.example
│   ├── crontab-agent-admin.example
│   └── etc-logrotate.d-agent-app
├── scripts/
│   ├── prepare-demo.sh             # (Mac) 환경 준비 및 제공 Agent 설치·검증
│   ├── bootstrap-orbstack.sh        # (Mac) 생성·점검·적용·검증 진입점
│   ├── demo-agent.sh                # (Mac) 시연용 Agent 기동·상태 확인·종료
│   ├── demo-logrotate.sh            # (Mac) 테스트 로그로 실제 순환 시연
│   ├── machine-setup.sh             # (Machine 안, root) 단계별 check / apply
│   └── monitor-cron.sh              # agent-admin crontab 항목 관리
└── docs/
    ├── b4-1-final-evidence.md       # 요구사항 수행 내역서
    ├── b4-1-ssh-firewall.md         # SSH·방화벽 실행 증거와 위협 모델
    ├── peer-review.md               # 동료평가 안내서
    ├── peer-review-command-guide.md # 동료평가 명령어 학습 안내서
    ├── peer-review-checklist.md     # 동료평가 항목 1~4(문항 19개) 답변
    ├── peer-review-details.md       # 상세 실습·검증 안내서
    ├── evidence/                    # 화면 증빙 20장, 회귀 출력 원본
    ├── learning/                    # 0~7강 학습자료
    └── b4-1-*.md 외                  # 기술별 상세 기록
```

## 7. 구현 범위와 한계

- **제공 Agent는 수정하지 않았습니다.** Agent가 요구하는 계정·권한·환경변수·포트 조건을 Linux 환경 쪽에서 맞췄습니다.
- **Agent는 상주 서비스가 아닙니다.** systemd 서비스로 등록하지 않았고, 이 미션에서 등록한 cron 작업도 Agent를 실행하지 않습니다([§1](#1-전체-시스템-구조)).
- **로그 순환은 엄격한 실시간 크기 제한이 아닙니다.** 하루 한 번 검사하며, 운영 Machine에서는 로그가 임계값(9 MiB)의 4%에도 못 미쳐 순환이 일어나지 않았습니다. 강제 순환은 하지 않았고 순환 동작은 테스트 Machine에서 검증했습니다([§4.4](#44-로그-순환-정책)).
- **경고 이력은 저장하지 않습니다.** `WARNING` 판정은 `monitor.sh`의 표준 출력에만 나오고 `monitor.log`에는 공식 형식의 측정값만 기록합니다. cron 작업은 표준 출력을 버리므로 자동 점검 중 경고가 있었는지는 남지 않습니다. CPU·MEM·DISK는 기록된 측정값을 임계값과 비교해 대부분 추정할 수 있지만(소수 첫째 자리로 반올림되어 경계값은 제외), 방화벽 비활성 경고는 로그로 알 수 없습니다.
  - **향후 개선 방향** — 공식 로그 형식은 유지하고, `WARNING`·`FAIL` 판정만 `logger`로 syslog에 남기거나 별도 경고 로그에 기록합니다. 별도 파일을 쓰면 logrotate 대상에도 추가하고, 같은 경고가 매분 반복되지 않도록 상태가 바뀔 때만 기록하는 방식을 검토합니다. 현재는 구현되어 있지 않습니다.
- **SSH 배너 확인과 로그인 인증은 서로 다른 검증입니다.** 화면 증빙(S1)은 20022에서 OpenSSH 배너가 응답하는 것까지를 보여 줍니다. 실제 키 로그인 성공은 Machine 기본 사용자로 확인한 텍스트 기록입니다([환경 문서 §10](docs/orbstack-environment.md#10-ssh-20022-구성-및-검증-기록)). `agent-*` 계정은 비밀번호가 잠겨 있고 SSH 키가 없어 원격 로그인 대상으로 구성하지 않았습니다.
- **`monitor.log`에는 두 형식이 함께 있습니다.** 공식 형식 도입(작업 18) 이전의 상세 형식 줄을 지우지 않았기 때문입니다. 형식 검사는 최근 줄을 기준으로 합니다.
- **보너스 과제는 수행하지 않았습니다.** `report.sh`, 7일 압축·30일 삭제 정책은 구현되어 있지 않습니다.
- **기술 검증 PASS는 제출·평가 완료가 아닙니다.** 값의 기준은 Owner가 제공한 공식 요구값과 제공 Agent의 실행 결과이며, 공식 미션 원문 전체는 저장소에 보관하지 않았습니다. 원문 최종 대조, 미션 제출, 공식 평가는 별도의 단계입니다.

**B4-2와의 관계.** 다음 미션 B4-2(시스템 장애 분석)는 이 미션에서 만든 Linux 환경과 `monitor.sh`를 그대로 재사용합니다. 그래서 B4-1의 설정은 Mac이 초기화되어도 다시 만들 수 있어야 했습니다. 재사용할 값과 주의사항은 [B4-2 인수인계](docs/b4-2-environment-handoff.md)에 있고, B4-2 저장소는 [Codyssey_B4-2](https://github.com/hyun02063185-AX-beginner/Codyssey_B4-2)입니다.

## 8. 학습 및 동료평가 자료

- [동료평가 시연 안내서](docs/peer-review.md) — STEP 0~11 핵심 명령과 미션 스토리
- [동료평가 명령어 학습 안내서](docs/peer-review-command-guide.md) — STEP 0~11 명령어의 옵션·실행 결과 해설
- [동료평가 확인 항목 답변](docs/peer-review-checklist.md) — 평가 항목 1~4(문항 19개)별 답변과 시연 STEP·미션 스토리 장면
- [상세 실습 및 검증 안내서](docs/peer-review-details.md) — 전체 명령과 필수 13개 항목별 근거
- [요구사항 수행 내역서](docs/b4-1-final-evidence.md) — 필수 13개 항목의 요구·적용값·명령·결과·증빙 위치
- [화면 증빙 S1~S10](docs/evidence/screenshots/README.md) — PNG 20장, 화면별 증명 범위
- 기술별 상세 기록 — [SSH·방화벽 증거와 위협 모델](docs/b4-1-ssh-firewall.md) · [OrbStack·SSH·UFW](docs/orbstack-environment.md) · [권한·ACL](docs/b4-1-permission-plan.md) · [Agent 실행](docs/b4-1-agent-runtime.md) · [monitor.sh](docs/b4-1-monitor.md) · [cron](docs/b4-1-cron.md) · [로그 순환](docs/b4-1-log-rotation.md) · [복구 자동화](docs/b4-1-recovery.md)
- [학습자료 0~7강](docs/learning/README.md) — 셸 기초부터 cron·logrotate까지
- [미션 스토리][story] — 미션의 작동 흐름을 단계별 시각 자료로 따라가기
- [개념지도][concepts] — 미션에 등장하는 개념 사이의 관계 탐색

[story]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story
[concepts]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story/concepts
