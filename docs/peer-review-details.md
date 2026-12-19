# B4-1 상세 실습 및 검증 안내서

10~15분 시연은 [동료평가 시연 안내서](peer-review.md)를 사용합니다. 이 문서는 이전의 상세 실습 명령과 확인 절차를 보존하며, 하단에 [필수 13개 항목과 검증 근거](#필수-13개-항목과-검증-근거)를 연결합니다. 3~5단계의 긴 기동·종료 명령은 수동 재현용입니다. 일반 시연은 [STEP 6](peer-review.md#step-6-agent-실행)과 [전체 정리](peer-review.md#전체-정리)의 스크립트를 사용합니다. 6단계의 70초 전후 비교도 기본 시연에서는 생략하고 이 문서에 보존합니다.

[Quick Start](../README.md#0-quick-start--환경-구축-및-시연-준비)에서 `[DONE] 실습 준비 완료`를 확인한 뒤 아래 명령을 Mac의 저장소 디렉터리에서 실행합니다. 필수 항목별 증빙과 설계 설명은 다음 자료에서 확인할 수 있습니다. [README](../README.md) · [미션 스토리][story] · [요구사항 수행 내역서](b4-1-final-evidence.md)

## 0. 실습 터미널 준비

**목적** · Herdr를 포함해 실습에 사용할 각 터미널에서 같은 Machine에 접속합니다.

```bash
export PATH="$HOME/.orbstack/bin:$PATH"
MACHINE=b4-lab
AGENT_BIN=/opt/agent-app/bin/agent-app-linux-x86
MONITOR_LOG=/var/log/agent-app/monitor.log
B() { orb -m "$MACHINE" sudo "$@" </dev/null; }

command -v orb
orb list
orb -m "$MACHINE" hostname
B stat -c '%U:%G %a %n' "$AGENT_BIN"
```

**정상 결과** · `orb` 경로가 표시되고, 목록의 대상 Machine은 `running`입니다. 호스트 이름은 대상 Machine 이름이며, Agent는 `root:agent-core 750`입니다. 환경 준비 때 `--machine NAME`을 지정했다면 위 `MACHINE`도 같은 이름으로 바꿉니다.

## 1. SSH와 방화벽 확인

**목적** · 관리 접속 포트와 Agent 포트에 적용된 접근 정책을 확인합니다.

```bash
B sshd -T | grep -E '^(port|permitrootlogin) '
B ss -ltnp | grep sshd
B ufw status verbose
```

**정상 결과** · `port 20022`, `permitrootlogin no`가 표시되고 sshd는 20022에서 LISTEN합니다. UFW는 `active`이며, 인바운드 기본 정책은 `deny`, 허용 포트는 TCP 20022·15034입니다. [README의 SSH·방화벽 설계](../README.md#21-서버-접근-ssh와-방화벽)

## 2. 그룹과 파일 권한 확인

**목적** · 운영 계정이 사용할 수 있는 디렉터리와 sudo 권한을 확인합니다.

```bash
B getent group agent-common agent-core
B stat -c '%U:%G %a %n' /opt/agent-app/{upload_files,api_keys,bin/monitor.sh} /var/log/agent-app
B getfacl -p /opt/agent-app/api_keys
B runuser -u agent-dev  -- ls /opt/agent-app/api_keys
B runuser -u agent-test -- ls /opt/agent-app/api_keys
orb -m "$MACHINE" sudo -l -U agent-admin
```

**정상 결과** · `agent-common`에는 admin·dev·test, `agent-core`에는 admin·dev가 있습니다. 세 디렉터리의 모드는 `2770`이고, `api_keys` 기본 ACL에 `default:group:agent-core:rwx`가 있습니다. `monitor.sh`는 `agent-dev:agent-core 750`입니다. `agent-dev`에는 키 파일명이 보이며 `agent-test`에는 `Permission denied`가 표시됩니다. `agent-admin`의 sudo 허용 명령은 `/usr/sbin/ufw status` 한 개입니다. [README의 계정·ACL 설계](../README.md#22-사용자그룹으로-나눈-접근-권한)

## 3. Agent 실행 및 LISTEN 확인

**목적** · Agent의 실행 환경과 Boot Sequence, 서비스 포트 소유 PID를 확인합니다.

먼저 터미널 1에서 환경변수와 기존 프로세스·포트 상태를 확인합니다.

```bash
B grep -E '^(AGENT_HOME|AGENT_PORT|AGENT_UPLOAD_DIR|AGENT_KEY_PATH|AGENT_LOG_DIR|AGENT_PROCESS_PATTERN)=' /etc/default/agent-app
B stat -c '%U:%G %a %n' /opt/agent-app/api_keys/secret.key
B pgrep -af '^[^[:space:]]*/agent-app-linux-x86([[:space:]]|$)'
B ss -Hltnp 'sport = :15034'
```

Agent 프로세스와 LISTEN 출력이 모두 비어 있을 때만 다음 명령을 실행합니다. 기존 Agent가 LISTEN 중이면 그 상태에서 4단계와 6단계를 진행하고, 5단계는 [장애 상태 증빙](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png)으로 설명합니다. 다른 프로세스가 포트를 사용 중이면 그대로 두고 Owner에게 확인합니다.

터미널 1에서 시연용 Agent를 별도 세션으로 실행합니다. 출력된 `DEMO_SESSION=… DEMO_ID=…` 한 줄을 터미널 2에 그대로 입력하면 이 실행만 식별할 수 있습니다.

```bash
B runuser -u agent-admin -- env -i --default-signal=INT PATH=/usr/bin:/bin HOME=/home/agent-admin \
  setsid --fork --wait bash -c '
  pgrep -af "^[^[:space:]]*/agent-app-linux-x86([[:space:]]|$)"
  [ "$?" -eq 1 ] || exit 1
  sockets=$(ss -Hltn "sport = :15034") || exit 1
  if [ -n "$sockets" ]; then printf "%s\n" "$sockets"; exit 1; fi
  cd "$HOME" || exit 1
  set -a
  . /etc/default/agent-app || exit 1
  set +a
  B4_DEMO_ID=$(cat /proc/sys/kernel/random/uuid) || exit 1
  export B4_DEMO_ID
  printf "DEMO_SESSION=%s DEMO_ID=%s\n" "$$" "$B4_DEMO_ID"
  exec "$1"
' _ "$AGENT_BIN"
```

터미널 2에서 0단계 설정을 적용하고 프로세스와 포트를 조회합니다.

```bash
B pgrep -af '^[^[:space:]]*/agent-app-linux-x86([[:space:]]|$)'
B ss -Hltnp 'sport = :15034'
```

**정상 결과** · `AGENT_KEY_PATH`는 `/opt/agent-app/api_keys`이며 키 파일은 `root:agent-core 640`입니다. Boot Sequence 5단계가 모두 `[OK]`이고 `Agent READY`가 표시됩니다. Agent는 부모·자식 프로세스로 나타나며, `0.0.0.0:15034`의 소켓 소유 PID가 두 PID 중 하나입니다. [README의 Agent 실행 환경](../README.md#23-환경변수-기반-agent-실행-환경) · [Boot Sequence 증빙](evidence/screenshots/S5-A-agent-boot-2026-11-17.png)

## 4. 정상 모니터링 확인

**목적** · Agent가 실행 중일 때 `monitor.sh`의 판정과 종료 코드를 확인합니다.

터미널 2에서 실행합니다. 수동 점검 기록은 임시 로그에 남깁니다.

```bash
monitor_demo() {
  local rc=0
  B runuser -u agent-admin -- env -i PATH=/usr/bin:/bin MONITOR_LOG_FILE="${DEMO_DIR:?}/monitor.log" \
    /opt/agent-app/bin/monitor.sh || rc=$?
  printf 'MONITOR_EXIT=%s\n' "$rc"
}
DEMO_DIR=$(B runuser -u agent-admin -- mktemp -d /tmp/b4-peer-review.XXXXXX) && monitor_demo
```

**정상 결과** · `OK PROCESS`, 소켓 소유 PID가 일치하는 `OK PORT`, `SUMMARY result=HEALTHY exit=0` 및 `MONITOR_EXIT=0`이 표시됩니다. `FIREWALL`·`CPU`·`MEM`·`DISK`의 판정도 확인합니다. [monitor.sh 동작 원리](../README.md#3-monitorsh-동작-원리) · [정상 상태 증빙](evidence/screenshots/S6-A-monitor-healthy-2026-11-18.png)

## 5. 시연용 Agent 종료 및 장애 감지 확인

**목적** · 직접 시작한 Agent 세션만 종료하고 `monitor.sh`의 장애 감지를 확인합니다.

터미널 2에 3단계에서 출력된 `DEMO_SESSION=… DEMO_ID=…`를 입력한 경우에만 실행합니다. 세션 리더의 실행 파일, 시연 식별자와 프로세스 그룹을 확인한 뒤 해당 그룹에 SIGINT를 보냅니다.

```bash
B runuser -u agent-admin -- bash -c '
  [[ $1 =~ ^[1-9][0-9]*$ && -n $2 ]] &&
    [[ $(readlink "/proc/$1/exe") == "$3" ]] &&
    grep -zqxF "B4_DEMO_ID=$2" "/proc/$1/environ" &&
    [[ $(ps -p "$1" -o pgid=,sid= | xargs) == "$1 $1" ]] ||
    { echo "시연용 Agent 세션을 확인할 수 없습니다" >&2; exit 1; }
  ps -o pid,pgid,args -s "$1" || exit 1
  kill -INT -- "-$1"
' _ "${DEMO_SESSION:?}" "${DEMO_ID:?}" "$AGENT_BIN"
```

터미널 1의 종료 메시지를 확인하고, 터미널 2에서 아래 조회 결과가 모두 비어 있을 때 `monitor_demo`를 다시 실행합니다.

```bash
B pgrep -af '^[^[:space:]]*/agent-app-linux-x86([[:space:]]|$)'
B ss -Hltnp 'sport = :15034'
```

```bash
monitor_demo
B cat "${DEMO_DIR:?}/monitor.log"
```

**정상 결과** · Agent와 LISTEN 소켓이 사라집니다. `FAIL PROCESS`, `FAIL PORT tcp/15034 not LISTEN`, `SUMMARY result=UNHEALTHY exit=1` 및 `MONITOR_EXIT=1`이 표시됩니다. 임시 로그에는 정상 점검에서 포트 소유 Agent PID가, 종료 후 점검에서 `PID:N/A`가 기록됩니다. [장애 상태 증빙](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png)

4단계에서 만든 임시 로그는 확인을 마친 뒤 정리합니다. 기존 Agent로 정상 상태만 확인한 경우에도 같은 명령을 사용합니다.

```bash
B runuser -u agent-admin -- rm -- "${DEMO_DIR:?}/monitor.log"
B runuser -u agent-admin -- rmdir -- "$DEMO_DIR"
```

동료평가 시연 안내서로 진행했다면 `DEMO_DIR` 대신 [전체 정리](peer-review.md#전체-정리)의 `DEMO_LOG` 정리 명령을 사용합니다.

## 6. cron과 로그 관리

**목적** · cron의 매분 실행으로 발생한 로그 증가와 로그 순환 정책을 확인합니다.

`sleep 70`에서 커서가 멈춘 것처럼 보여도 정상입니다. 60초보다 길게 기다려 매분 실행이 최소 한 번 들어가게 합니다.

```bash
B systemctl is-active cron
B crontab -u agent-admin -l
B stat -c 'inode=%i %U:%G %a %n' "$MONITOR_LOG"
B wc -l "$MONITOR_LOG"
sleep 70
B stat -c 'inode=%i %U:%G %a %n' "$MONITOR_LOG"
B wc -l "$MONITOR_LOG"
B tail -n 3 "$MONITOR_LOG"
B cat /etc/logrotate.d/agent-app
B logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|considering|needs? rotating'
B systemctl is-active logrotate.timer
B systemctl list-timers logrotate.timer --no-pager
```

*inode를 확인하는 이유* · inode는 파일 시스템이 파일마다 붙이는 고유 번호입니다. 이름이 같아도 파일이 새로 만들어지면(예: 로그 순환) inode가 바뀝니다. 대기 전후 inode가 같아야 "같은 파일에 줄이 추가되었다"고 판단할 수 있습니다.

**정상 결과** · cron이 `active`이고 crontab에 `* * * * * MONITOR_TRIGGER=cron /opt/agent-app/bin/monitor.sh …`가 있습니다. 수동 점검이나 순환이 없는 70초 동안 같은 inode의 운영 로그(`agent-admin:agent-core 660`)에서 줄 수가 1개 이상 늘고, 최근 기록은 약 1분 간격입니다. logrotate 정책은 `size 9M`·`rotate 9`이며, 시험 출력은 `9437184 bytes (9 rotations)`, 타이머는 `active`입니다. [README의 로그 순환 설계](../README.md#44-로그-순환-정책) · [cron 증빙](evidence/screenshots/S9-cron-2026-11-18.png)

## 7. 준비 상태 다시 점검

**목적** · 시연 후 Machine 설정이 저장소의 기준과 일치하는지 확인합니다.

```bash
./scripts/bootstrap-orbstack.sh --machine "$MACHINE" check --no-run
```

**정상 결과** · 마지막 점검 줄에 `diff=0`이 표시됩니다. `[PEND] agent`는 부트스트랩에서 다루지 않는 제공 바이너리 단계입니다. Agent 파일의 검증 결과는 준비 스크립트의 `[DONE]`과 0단계의 `stat` 출력에서 확인합니다. [복구 자동화 문서](b4-1-recovery.md)

## 필수 13개 항목과 검증 근거

각 항목의 전체 명령, 적용값 및 실측 근거는 [요구사항 수행 내역서 §2](b4-1-final-evidence.md#2-항목별-수행-내역)에 있습니다. 번호는 수행 내역서의 필수 항목 순서입니다.

1. **SSH 20022와 root 로그인 차단** · [STEP 1](peer-review.md#step-1-ssh-원격-접속) · [SSH 접속 검증](orbstack-environment.md#10-ssh-20022-구성-및-검증-기록)
2. **UFW 인바운드 기본 차단과 허용 포트** · [STEP 2](peer-review.md#step-2-방화벽) · [UFW 상태 증빙](evidence/screenshots/S2-ufw-2026-11-14.png)
3. **계정 3개와 그룹 2개** · [STEP 3](peer-review.md#step-3-사용자와-그룹) · [계정·그룹 증빙](evidence/screenshots/S3-A-users-groups-2026-11-16.png)
4. **디렉터리 권한과 ACL** · [STEP 4](peer-review.md#step-4-디렉터리-접근-권한) · [계정별 읽기·쓰기 회귀 결과](evidence/task22-closeout-regression.txt) `RW matrix`
5. **Agent 환경변수 5개** · [STEP 5](peer-review.md#step-5-환경변수) · [환경변수·키 파일 증빙](evidence/screenshots/S4-env-key-2026-11-17.png)
6. **Agent 시작 점검과 TCP 15034 LISTEN** · [STEP 6](peer-review.md#step-6-agent-실행) · [시작 점검](evidence/screenshots/S5-A-agent-boot-2026-11-17.png) · [포트 소유 PID](evidence/screenshots/S5-B-agent-listen-2026-11-17.png)
7. **`monitor.sh` 구현과 권한** · [STEP 7](peer-review.md#step-7-모니터링-스크립트) · [소스](../bin/monitor.sh) · [권한 증빙](evidence/screenshots/S3-B1-folder-permissions-2026-11-16.png)
8. **프로세스·포트 Health Check와 종료 코드** · [STEP 7](peer-review.md#step-7-모니터링-스크립트) · [전체 정리](peer-review.md#전체-정리) · [정상](evidence/screenshots/S6-A-monitor-healthy-2026-11-18.png) · [장애](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png)
9. **방화벽 비활성 경고** · [STEP 8](peer-review.md#step-8-장애와-경고-판정) · [UFW 비활성 시험](b4-1-monitor.md#작업-19-ufw-상태-점검과-최소-권한)
10. **CPU·메모리·디스크 수집과 임계값 경고** · [STEP 8](peer-review.md#step-8-장애와-경고-판정) · [임계값 검증 화면](evidence/screenshots/README.md#s7--자원-사용률임계값-2026-11-18)
11. **`monitor.log` 형식과 누적 기록** · [STEP 9](peer-review.md#step-9-로그-기록) · [운영 로그 증빙](evidence/screenshots/S8-monitor-log-2026-11-18.png)
12. **로그 순환 크기 및 보관 개수** · [STEP 11](peer-review.md#step-11-logrotate) · [별도 Machine 순환 시험](b4-1-log-rotation.md)
13. **`agent-admin` Cron 작업의 매분 실행** · [STEP 10](peer-review.md#step-10-cron) · [Cron과 로그 증가 증빙](evidence/screenshots/S9-cron-2026-11-18.png)

[story]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story
