# B4-1 동료평가 시연 안내서

[README Quick Start](../README.md#0-quick-start--환경-구축-및-시연-준비)의 환경 구축 스크립트에서 SSH, 방화벽, 사용자, 접근 권한, `monitor.sh`, cron, logrotate 설정을 이미 완료합니다. 이 안내서는 **구축된 환경의 설정과 실제 동작을 단계별로 검증하는 문서**입니다. Agent만 STEP 6에서 수동으로 실행합니다.

자동으로 구축된 항목과 사용한 명령어는 [README의 환경 구축 요약표](../README.md#환경-구축-시-자동-수행하는-작업)에서 확인합니다.

시연은 STEP 0~5에 4분, STEP 6~8에 4분, STEP 9~11과 정리에 4분을 잡습니다. 각 STEP의 결과를 확인한 뒤 하단의 미션 스토리에서 개념을 설명합니다.

`구성 참고`는 환경을 만들 때 사용한 명령입니다. 시연에서는 `시연` 코드 블록을 실행합니다. 전체 명령과 필수 13개 항목별 근거는 [상세 실습 안내서](peer-review-details.md)와 [요구사항 수행 내역서](b4-1-final-evidence.md)에 있습니다. 명령어와 옵션의 의미는 각 STEP 하단의 [명령어 해설](peer-review-command-guide.md) 링크에서 확인합니다. 확인표 항목별 답변은 [동료평가 확인 항목 답변](peer-review-checklist.md)에 있습니다.

## STEP 0. Linux 서버 준비

교육장 Mac에서 OrbStack으로 Ubuntu 24.04 실습 서버를 구성했습니다.

> **구성 참고** · `orb create ubuntu:noble b4-lab`로 Ubuntu Machine을 만듭니다. Quick Start에서 환경 준비 스크립트가 이 작업을 수행합니다.

| Herdr 터미널 | 용도 |
|---|---|
| 터미널 1 | Agent 실행 및 동작 출력 확인 |
| 터미널 2 | 환경 설정 검증, 모니터링, 로그 조회 |

**시연** · 터미널 1과 2에서 각각 저장소 디렉터리를 열고 실행합니다. **새 터미널을 열 때마다 아래 초기 설정을 다시 실행합니다.** 다른 이름으로 준비했다면 `MACHINE`을 바꿉니다.

```bash
export PATH="$HOME/.orbstack/bin:$PATH"
MACHINE=b4-lab
MONITOR_LOG=/var/log/agent-app/monitor.log
B() { orb -m "$MACHINE" sudo "$@" </dev/null; }

orb list
```

`orb list`는 Machine의 상태, 배포판과 아키텍처를 보여 줍니다. `B`는 뒤에 붙인 명령을 해당 Machine 안에서 root로 실행하는 함수입니다.

**확인** · `b4-lab`이 `running`이며 `ubuntu noble amd64`로 표시됩니다.

아래 오류는 현재 터미널에 초기 설정이 없다는 뜻입니다. Ubuntu 환경을 다시 구축할 필요 없이 위 초기 설정을 다시 실행합니다.

| 오류 | 확인할 것 |
|---|---|
| `command not found: orb` | `PATH` 설정 |
| `command not found: B` | `B` 함수 선언 |
| `--machine에 Machine 이름을 지정하세요.` | `MACHINE` 변수 |

[미션 스토리 1/13 · Linux 서버 준비][scene1] · [명령어 해설 · STEP 0](peer-review-command-guide.md#step-0-linux-서버-준비)

## STEP 1. SSH 원격 접속

SSH 관리 포트는 TCP 20022이며 root 원격 로그인은 차단돼 있습니다.

> **구성 참고** · `sshd -t`로 `Port 20022`와 `PermitRootLogin no`를 포함한 설정을 검사한 뒤 `systemctl enable --now ssh.service`로 서비스를 켭니다.

**시연**

```bash
B sshd -T | grep -E '^(port|permitrootlogin) '
nc -zv -G 3 "${MACHINE}.orb.local" 20022
```

`sshd -T`는 SSH가 사용하는 최종 설정을 보여 줍니다. `nc`는 Mac에서 해당 포트로 TCP 연결이 되는지 확인합니다.

**확인** · `port 20022`, `permitrootlogin no`가 나오고 20022 연결이 성공합니다.

[미션 스토리 2/13 · SSH 원격 접속 환경 구성][scene2] · [명령어 해설 · STEP 1](peer-review-command-guide.md#step-1-ssh-원격-접속)

## STEP 2. 방화벽

UFW는 외부에서 들어오는 연결을 기본 차단하고 SSH 20022와 Agent 15034만 허용합니다.

> **구성 참고** · `ufw default deny incoming`으로 기본 정책을 정하고, `ufw allow 20022/tcp`와 `ufw allow 15034/tcp`로 필요한 포트를 엽니다.

**시연**

```bash
B ufw status verbose
```

`ufw status verbose`는 방화벽 상태와 기본 정책, 포트별 허용 규칙을 함께 보여 줍니다.

**확인** · `Status: active`, `deny (incoming)`, TCP 20022·15034의 `ALLOW IN` 규칙이 보입니다. IPv6 규칙은 `(v6)`로 표시됩니다.

[미션 스토리 3/13 · 방화벽 설정][scene3] · [명령어 해설 · STEP 2](peer-review-command-guide.md#step-2-방화벽)

## STEP 3. 사용자와 그룹

운영·개발·테스트 계정에 공용 그룹을 부여하고, 운영·개발 계정에 핵심 그룹을 추가했습니다.

> **구성 참고** · `useradd -m -s /bin/bash agent-dev`로 계정을 만듭니다. `-m`은 홈 디렉터리를 만들고 `-s`는 로그인 셸을 지정합니다. `groupadd agent-core`로 그룹을 만들고 `usermod -aG agent-common,agent-core agent-dev`로 개발 계정의 소속을 추가합니다.

**시연**

```bash
B getent group agent-common agent-core
```

`getent group`은 각 그룹의 등록 정보와 구성원을 보여 줍니다.

**확인** · `agent-common`은 `agent-admin`·`agent-dev`·`agent-test`, `agent-core`는 `agent-admin`·`agent-dev`입니다.

[미션 스토리 4/13 · 사용자와 그룹 구성][scene4] · [명령어 해설 · STEP 3](peer-review-command-guide.md#step-3-사용자와-그룹)

## STEP 4. 디렉터리 접근 권한

키 디렉터리는 운영·개발 계정만 접근할 수 있습니다. 새 파일에도 핵심 그룹의 권한이 적용되도록 구성했습니다.

> **구성 참고** · `install -d -o root -g agent-core -m 2770 /opt/agent-app/api_keys`로 디렉터리를 만들고 `setfacl -d`로 기본 ACL을 설정합니다.

**시연**

```bash
B getfacl -p /opt/agent-app/api_keys
B runuser -u agent-dev  -- ls /opt/agent-app/api_keys
B runuser -u agent-test -- ls /opt/agent-app/api_keys
```

`getfacl`은 디렉터리의 접근 권한을 표시합니다. `runuser -u`는 같은 `ls`를 서로 다른 계정의 권한으로 실행합니다.

**확인** · 기본 ACL에 `default:group:agent-core:rwx`가 있습니다. 개발 계정에는 `secret.key` 파일명이 보이고, 테스트 계정은 `Permission denied`를 받습니다.

[미션 스토리 5/13 · 디렉터리 접근 권한 설정][scene5] · [명령어 해설 · STEP 4](peer-review-command-guide.md#step-4-디렉터리-접근-권한)

## STEP 5. 환경변수

Agent에 필요한 경로와 포트를 `/etc/default/agent-app` 한 곳에서 관리합니다.

> **구성 참고** · 실행 셸에서 `set -a`, `. /etc/default/agent-app`, `set +a` 순으로 설정을 읽어 Agent에 전달합니다.

**시연**

```bash
B grep -E '^AGENT_(HOME|PORT|UPLOAD_DIR|KEY_PATH|LOG_DIR)=' /etc/default/agent-app
```

`grep`은 Agent가 사용하는 환경변수 다섯 줄만 골라 보여 줍니다.

**확인** · 포트는 `15034`이고, `AGENT_KEY_PATH`는 키 파일이 들어 있는 디렉터리 `/opt/agent-app/api_keys`입니다.

[미션 스토리 6/13 · 환경변수를 이용한 프로그램 실행 환경 설정][scene6] · [명령어 해설 · STEP 5](peer-review-command-guide.md#step-5-환경변수)

## STEP 6. Agent 실행

Agent를 `agent-admin` 권한으로 실행하면 시작 점검을 거쳐 TCP 15034에서 연결을 받습니다.

> **구성 참고** · `install -o root -g agent-core -m 0750`으로 제공 바이너리를 배치합니다. 시연 스크립트는 `runuser`로 실행 계정을 바꾸고 `setsid`로 별도 세션을 만듭니다.

**시연** · 터미널 1에서 실행합니다. Agent는 계속 동작하므로 터미널 1을 그대로 둡니다.

```bash
./scripts/demo-agent.sh --machine "$MACHINE" start
```

출력된 `DEMO_RUN=PID:UUID` **한 줄 전체**를 터미널 2에 붙여 넣고 실행합니다. 아래는 형식 예시이며, 실제로는 자신의 터미널 1에 출력된 값을 사용합니다. PID만 복사하면 STEP 8의 종료 명령이 실패합니다.

```text
DEMO_RUN=336752:e7efe11a-276f-4c8e-9862-5220f85c171e
```

이어서 터미널 2에서 실행합니다.

```bash
./scripts/demo-agent.sh --machine "$MACHINE" status
```

`start`는 기동 전에 기존 Agent와 포트 사용 여부를 확인합니다. `status`는 프로세스 PID와 15034 리스너의 소유 PID를 보여 줍니다. 두 명령은 내부에서 `pgrep -af`로 실행 파일 이름과 일치하는 프로세스의 PID와 명령줄을 찾고, `ss -Hltnp 'sport = :15034'`로 15034에서 LISTEN 중인 TCP 소켓과 소유 프로세스를 조회합니다.

**확인** · 시작 점검 5단계가 모두 `[OK]`이고 `Agent READY`가 나옵니다. `0.0.0.0:15034`의 소유 PID가 Agent 프로세스 목록에 있습니다.

`start`가 `[FAIL] 기존 Agent 또는 TCP 15034 리스너가 있어…`로 멈추면 중복 실행 방지 기능이 동작한 것입니다. 임의로 프로세스를 종료하지 말고 `status`로 확인합니다. 이미 실행 중인 Agent가 리스너를 소유하면 STEP 7에서 정상 상태를 확인하고, STEP 8은 장애 증빙으로 설명합니다. 다른 프로그램이 리스너를 소유하면 현재 상태를 유지하고 Owner에게 확인합니다. [장애 감지 증빙](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png)

[미션 스토리 7/13 · 제공 Agent 실행과 시작 점검][scene7] · [명령어 해설 · STEP 6](peer-review-command-guide.md#step-6-agent-실행)

## STEP 7. 모니터링 스크립트

`monitor.sh`는 Agent 프로세스, 포트 소유 PID, 방화벽과 자원 사용량을 한 차례 점검하고 종료합니다. 환경 구축 때 이미 설치된 스크립트이므로, 여기서는 새로 작성하지 않고 실행해 검증합니다.

> **구성 참고** · `install -o agent-dev -g agent-core -m 0750`으로 `monitor.sh`를 배치해 운영 계정이 그룹 권한으로 실행할 수 있게 합니다.

**시연** · 터미널 2에서 실행합니다.

```bash
B stat -c '%U:%G %a %n' /opt/agent-app/bin/monitor.sh
monitor_demo() {
  local rc=0
  B runuser -u agent-admin -- env -i PATH=/usr/bin:/bin MONITOR_LOG_FILE="${DEMO_LOG:?}" \
    /opt/agent-app/bin/monitor.sh || rc=$?
  printf 'MONITOR_EXIT=%s\n' "$rc"
}
DEMO_LOG=$(B runuser -u agent-admin -- mktemp /tmp/b4-peer-monitor.XXXXXX) && monitor_demo
```

`stat`은 스크립트의 소유자와 권한을 확인합니다. `monitor_demo`는 운영 계정으로 점검해 종료 코드를 출력하고, 운영 로그와 구분된 시연용 로그에 기록합니다.

**확인** · `agent-dev:agent-core 750`, `OK PROCESS`, 소켓 소유 PID가 일치하는 `OK PORT`, `HEALTHY`, `MONITOR_EXIT=0`이 보입니다.

[미션 스토리 8/13 · Bash 점검 스크립트 monitor.sh 작성][scene8] · [명령어 해설 · STEP 7](peer-review-command-guide.md#step-7-모니터링-스크립트)

## STEP 8. 장애와 경고 판정

Agent 프로세스 또는 포트 점검이 실패하면 장애로 표시합니다. 방화벽 비활성이나 자원 임계값 초과는 경고로 표시합니다.

> **구성 참고** · `monitor.sh`는 제한된 sudo 권한으로 `sudo -n /usr/sbin/ufw status`를 실행합니다. CPU·메모리·디스크의 기본 경고 임계값은 각각 20%·10%·80%입니다.

**시연** · 터미널 2에서 운영 계정의 sudo 권한을 확인합니다.

```bash
orb -m "$MACHINE" sudo -l -U agent-admin
```

`sudo -l -U`는 지정한 계정이 sudo로 실행할 수 있는 명령을 보여 줍니다.

STEP 6에서 시연용 Agent를 직접 시작한 경우 이어서 실행합니다. Agent를 의도적으로 종료하고 `monitor.sh`를 다시 실행하여 장애 감지 기능이 정상적으로 작동하는지 확인합니다.

```bash
./scripts/demo-agent.sh --machine "$MACHINE" stop "${DEMO_RUN:?}" && monitor_demo
```

`stop`은 실행 파일, 시연 식별자, 세션을 확인한 뒤 그 세션에만 종료 신호를 보냅니다. 종료가 확인되면 같은 점검을 다시 실행합니다. `DEMO_RUN`이 없거나 불완전하면 종료와 점검을 모두 실행하지 않으므로, [STEP 6](#step-6-agent-실행)의 안내대로 한 줄 전체를 다시 복사합니다. 기존 Agent를 사용 중이면 이 명령 대신 STEP 6의 장애 감지 증빙으로 설명합니다.

**확인** · 허용 명령은 `(root) NOPASSWD: /usr/sbin/ufw status` 한 개입니다. Agent 종료 후 `FAIL PROCESS`, `FAIL PORT`, `UNHEALTHY`, `MONITOR_EXIT=1`이 보입니다. **이 출력은 실습 실패가 아니라 장애 감지 시험의 기대 결과입니다.** UFW 비활성 및 임계값 경고는 기존 검증 결과로 설명합니다. [방화벽·자원 경고 근거](peer-review-details.md#필수-13개-항목과-검증-근거)

[미션 스토리 9/13 · 장애와 경고 판정][scene9] · [명령어 해설 · STEP 8](peer-review-command-guide.md#step-8-장애와-경고-판정)

## STEP 9. 로그 기록

점검할 때마다 시각, Agent PID와 자원 사용률을 한 줄씩 누적합니다. 장애 판정과 종료 코드는 화면에만 출력하고 로그에는 기록하지 않습니다.

| 구분 | 시연용 로그 | 운영 로그 |
|---|---|---|
| 변수 | `DEMO_LOG` | `MONITOR_LOG` |
| 기록 | 수동 점검할 때 | cron을 통해 매분 |
| 목적 | 동료평가 기능 검증 | 지속적인 운영 기록 |

> **구성 참고** · 최초 운영 로그를 `install -o agent-admin -g agent-core -m 0660 /dev/null /var/log/agent-app/monitor.log`로 만듭니다.

**시연**

```bash
B cat "${DEMO_LOG:?}"
B stat -c '%U:%G %a %n' "$MONITOR_LOG"
```

`cat`은 STEP 7·8의 시연용 기록을 보여 줍니다. `stat`은 Cron이 쓰는 운영 로그의 소유권과 권한을 보여 줍니다.

**확인** · 정상 점검 줄에는 소켓을 소유한 Agent PID가, 종료 후 점검 줄에는 `PID:N/A`가 기록됩니다. 두 줄에 CPU·MEM·DISK 사용률이 있고, 운영 로그의 권한은 `agent-admin:agent-core 660`입니다. 기존 Agent를 종료하지 않고 STEP 8을 증빙으로 대체했다면 시연용 로그에 정상 점검 한 줄만 있어도 정상이며, 그 PID는 STEP 6 `status`의 15034 소유 PID와 같습니다.

[미션 스토리 10/13 · 점검 결과 기록][scene10] · [명령어 해설 · STEP 9](peer-review-command-guide.md#step-9-로그-기록)

<a name="6-cron과-로그-관리"></a>

## STEP 10. Cron

`agent-admin`의 Cron 작업이 `monitor.sh`를 매분 실행해 운영 로그를 갱신합니다.

> **구성 참고** · Machine에서 `bash scripts/monitor-cron.sh install`로 `agent-admin`의 예약 작업을 등록합니다.

**시연** · `sleep 70`에서 커서가 멈춘 것처럼 보여도 정상입니다. 70초 동안 기다린 후 로그 줄 수와 최근 기록을 자동으로 다시 확인합니다. 기다리는 동안 [미션 스토리 11/13][scene11]으로 자동 모니터링 원리와 별표 다섯 개의 의미를 설명합니다.

```bash
B systemctl is-active cron
B crontab -u agent-admin -l
B stat -c 'inode=%i' "$MONITOR_LOG"
B wc -l "$MONITOR_LOG"
sleep 70
B stat -c 'inode=%i' "$MONITOR_LOG"
B wc -l "$MONITOR_LOG"
B tail -n 2 "$MONITOR_LOG"
```

`crontab -l`은 예약 작업을 보여 줍니다. `wc -l`은 줄 수를, `tail`은 최근 기록 시각을 확인합니다.

**확인** · Cron은 `active`이고 `* * * * *`로 시작하는 `monitor.sh` 작업이 있습니다. 같은 inode의 운영 로그에서 줄 수가 늘고 최근 기록 시각은 약 1분 차이입니다. Agent가 종료되어도 cron은 계속 동작하므로 `PID:N/A`가 기록될 수 있습니다.

[미션 스토리 11/13 · cron을 이용한 자동 점검][scene11] · [명령어 해설 · STEP 10](peer-review-command-guide.md#step-10-cron)

## STEP 11. Logrotate

하루 한 번 로그 크기를 검사하고, 9 MiB 이상이면 순환합니다. 활성 로그를 포함해 최대 10개를 관리합니다.

> **구성 참고** · `/etc/logrotate.d/agent-app`에 `size 9M`과 `rotate 9`를 지정하고 `systemctl enable --now logrotate.timer`로 검사 일정을 켭니다.

**시연**

```bash
B logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|considering log|needs? rotating'
B systemctl list-timers logrotate.timer --no-pager
```

`logrotate -d`는 **실제 파일을 순환하거나 삭제하지 않고** 정책과 적용 대상만 검증합니다. `list-timers`는 검사 일정을 보여 줍니다.

**확인** · `monitor.log`에 `9437184 bytes (9 rotations)`가 표시되고 `logrotate.timer`에 다음 검사 시각이 보입니다. 실제 순환 과정은 [미션 스토리 12/13][scene12]의 파일 이동 시각화로 설명합니다.

[미션 스토리 12/13 · logrotate를 이용한 로그 관리][scene12] · [명령어 해설 · STEP 11](peer-review-command-guide.md#step-11-logrotate)

## 전체 정리

보안 설정으로 실행 환경을 보호하고, Agent 상태를 점검해 기록합니다. Cron은 점검을 예약하고 Logrotate는 누적 로그를 관리합니다.

**Agent 상태 확인** · 터미널 2에서 실행합니다.

```bash
./scripts/demo-agent.sh --machine "$MACHINE" status
```

STEP 8에서 이미 종료했다면 아래처럼 표시되며, 다시 종료할 필요가 없습니다.

```text
Agent 프로세스
없음
TCP 15034
LISTEN 없음
```

이번 시연에서 직접 시작한 Agent가 아직 실행 중이고 유효한 `DEMO_RUN`이 있는 경우에만 종료한 뒤 `status`를 다시 확인합니다. 기존 Agent는 종료하지 않습니다.

```bash
./scripts/demo-agent.sh --machine "$MACHINE" stop "${DEMO_RUN:?}"
```

**로그 정리** · 터미널 2에서 STEP 7의 시연용 로그만 삭제합니다. 기존 Agent를 사용한 경우에도 같습니다. 운영 로그와 cron 설정은 그대로 유지합니다.

```bash
[[ "${DEMO_LOG:-}" == /tmp/b4-peer-monitor.?????? ]] &&
  B runuser -u agent-admin -- rm -- "$DEMO_LOG" && unset DEMO_LOG
```

경로가 `mktemp`로 만든 형식과 일치할 때만 운영 계정 권한으로 삭제합니다. 추가 검증은 [상세 실습 안내서](peer-review-details.md#7-준비-상태-다시-점검)에 있습니다.

[미션 스토리 13/13 · 완성된 서버 운영 환경][scene13] · [명령어 해설 · 전체 정리](peer-review-command-guide.md#전체-정리)

[scene1]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=1
[scene2]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=2
[scene3]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=3
[scene4]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=4
[scene5]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=5
[scene6]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=6
[scene7]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=7
[scene8]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=8
[scene9]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=9
[scene10]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=10
[scene11]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=11
[scene12]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=12
[scene13]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=13
