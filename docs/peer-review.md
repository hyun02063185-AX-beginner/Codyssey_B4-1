# B4-1 동료평가 안내서

이 문서는 동료평가 시간에 **무엇을 어떤 순서로 보여 주고, 어떤 명령으로 확인하는지**를 정리한 시연 대본입니다. 구조와 설계 이유는 [README](../README.md)를 기본 설명 자료로 사용하고, 여기서는 반복하지 않습니다.

- 공식 동료평가 문항 원문은 이 저장소에 없습니다. 아래 확인 항목은 [요구사항 수행 내역서](b4-1-final-evidence.md)의 필수 13개 항목을 기준으로 구성했으며, 평가 통과를 판정하지 않습니다.
- 모든 명령은 **교육장 Mac 터미널**에서 실행합니다. Mac에는 sudo가 필요 없고, 권한이 필요한 명령은 Machine 안에서 실행됩니다.
- **[상태 변경]** 표시로 Machine 설정·프로세스·파일을 바꾸는 작업을 구분합니다. `check --no-run`은 점검용 파일을 임시로 전송하고 정리하며, 지속 설정은 바꾸지 않습니다.
- 시각·PID·사용률은 실행할 때마다 달라집니다. 판단 기준은 아래 "확인할 것"입니다.

## 0. 시연 준비

```bash
cd Codyssey_B4-1
B() { orb -m b4-lab sudo "$@"; }          # Machine 안에서 root로 실행하는 단축 함수
IP=$(orb -m b4-lab bash -c "ip -4 -o addr show scope global | awk '{print \$4}' | cut -d/ -f1 | head -1"); echo "$IP"
```

**Machine이 없을 때**(교육장 Mac 초기화 직후 등)는 각 단계의 근거 화면을 보여 줍니다. 환경을 다시 만드는 명령은 7단계에 있습니다. 4·5단계를 시연하려면 제공 Agent 실행 파일도 배치해야 합니다.

## 시연 순서 한눈에 보기

| 단계 | 주제 | README | 관련 필수 항목 | 근거 화면 |
|---|---|---|---|---|
| 1 | 미션 목적과 전체 구조 | [§1](../README.md#1-전체-시스템-구조) | — | — |
| 2 | 서버 접근과 보안 정책 | [§2.1](../README.md#21-서버-접근-ssh와-방화벽) | 1, 2 | S1, S2 |
| 3 | 사용자·그룹별 접근 권한 | [§2.2](../README.md#22-사용자그룹으로-나눈-접근-권한) | 3, 4 | S3 |
| 4 | Agent 실행 환경 | [§2.3](../README.md#23-환경변수-기반-agent-실행-환경) | 5, 6 | S4, S5 |
| 5 | 정상·장애 상태의 `monitor.sh` | [§3](../README.md#3-monitorsh-동작-원리), [§4.2](../README.md#42-정상-상태와-장애-상태-비교) | 7~10 | S6, S7 |
| 6 | cron과 로그 관리 | [§4.3](../README.md#43-cron-매분-자동-실행), [§4.4](../README.md#44-로그-순환-정책) | 11~13 | S8, S9, S10 |
| 7 | 재현 가능한 환경 구축 | [§5](../README.md#5-실행-환경과-재현-방법) | 복구 자동화 | — |

## 1. 미션 목적과 전체 구조 (2분)

README 첫 화면과 §1 구조도를 함께 보며 설명합니다.

확인할 것:
- 교육장 Mac(Host)과 Ubuntu Machine의 역할 구분, Mac에서 sudo를 쓰지 않는 이유
- cron이 실행하는 것은 `monitor.sh`뿐이고, Agent는 수동 실행, logrotate는 `logrotate.timer`가 실행한다는 점
- 직접 작성한 것(`monitor.sh`, 복구 스크립트)과 제공받은 것(Agent)의 구분

## 2. 서버 접근과 보안 정책

```bash
B sshd -T | grep -E '^(port|permitrootlogin) '
B ss -tlnp | grep sshd
B ufw status verbose
for p in 20022 22 15035; do
  nc -z -G 3 "$IP" "$p" && echo "$p connected" || echo "$p connection failed"
done
```

확인할 것:
- `port 20022`, `permitrootlogin no`, sshd는 20022에서만 LISTEN(22 없음)
- `Status: active`, `Default: deny (incoming)`, 허용 규칙은 20022·15034(IPv4·IPv6)뿐
- Mac에서 20022는 연결 성공, 22와 15035는 연결 실패. 실패 원인을 판단하려면 LISTEN 상태와 UFW 규칙을 함께 봅니다.

설명 포인트: SSH 배너나 TCP 연결 성공은 서버가 응답한다는 뜻이지 로그인 인증 성공과는 다릅니다. root 차단을 설정 때문이라고 판단한 근거(유효한 키로도 `ROOT LOGIN REFUSED`)는 [환경 문서 §10](orbstack-environment.md#10-ssh-20022-구성-및-검증-기록)에 있습니다.

근거 화면: [S1 설정](evidence/screenshots/S1-ubuntu-ssh-2026-11-14.png) · [S1 배너](evidence/screenshots/S1-ssh-banner-2026-11-14.png) · [S2 UFW](evidence/screenshots/S2-ufw-2026-11-14.png) · [TCP 연결 시험](evidence/screenshots/S1-S2-tcp-connect-2026-11-14.png)

## 3. 사용자·그룹별 접근 권한

```bash
B getent group agent-common agent-core
B stat -c '%U:%G %a %n' /opt/agent-app/upload_files /opt/agent-app/api_keys /var/log/agent-app /opt/agent-app/bin/monitor.sh
B getfacl -p /opt/agent-app/api_keys
B runuser -u agent-dev  -- ls /opt/agent-app/api_keys      # 그룹 구성원: 목록 보임
B runuser -u agent-test -- ls /opt/agent-app/api_keys      # 비구성원: Permission denied
orb -m b4-lab sudo -l -U agent-admin                      # agent-admin의 sudo 허용 목록
```

확인할 것:
- `agent-common` = admin·dev·test, `agent-core` = admin·dev
- 세 디렉터리 모두 `2770`(setgid 포함), `monitor.sh`는 `agent-dev:agent-core 750`
- `getfacl`의 `flags: -s-`와 `default:group:agent-core:rwx`(새 파일에도 그룹 권한 유지)
- `agent-test`는 `api_keys`에 접근할 수 없음
- `agent-admin`의 sudo는 `(root) NOPASSWD: /usr/sbin/ufw status` 한 줄뿐

설명 포인트: 계정별 읽기·쓰기 결과표는 README §2.2에 있습니다. 쓰기 시험은 파일을 만들고 지우는 작업이라 시연에서는 생략하고 [회귀 기록](evidence/task22-closeout-regression.txt) `## RW matrix`를 근거로 제시합니다.

근거 화면: [S3-A 사용자·그룹](evidence/screenshots/S3-A-users-groups-2026-11-16.png) · [S3-B1 폴더 권한](evidence/screenshots/S3-B1-folder-permissions-2026-11-16.png) · [S3-B2 ACL·sudo](evidence/screenshots/S3-B2-acl-sudo-2026-11-16.png)

## 4. Agent 실행 환경

```bash
B grep -v '^#' /etc/default/agent-app
B stat -c '%U:%G %a %n' /opt/agent-app/api_keys/secret.key
```

Agent를 실행하기 전에 이미 실행 중인 Agent나 15034 포트를 쓰는 프로세스가 있는지 확인합니다.

```bash
B pgrep -af '^/opt/agent-app/bin/agent-app-linux-x86'
B ss -Hltnp 'sport = :15034'
```

- **둘 다 비어 있으면** 아래 절차로 시연용 Agent를 실행합니다.
- **이미 Agent가 실행 중이면** 종료하지 말고 그 Agent로 4단계와 5단계의 정상 상태를 확인합니다. 시연용으로 실행한 Agent가 아니므로 장애 상태는 [S6-B 화면](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png)으로 설명합니다. 종료는 Owner가 확인한 경우에만 합니다.
- **Agent가 아닌 프로세스가 15034를 쓰고 있으면** Agent를 실행하지 않습니다(Boot Sequence의 포트 확인 단계에서 실패합니다). 그 프로세스도 임의로 종료하지 않고 Owner에게 확인합니다.

터미널 1에서 시연용 Agent를 실행합니다. **[상태 변경: Agent 수동 실행]**

```bash
orb -m b4-lab sudo runuser -u agent-admin -- env -i PATH=/usr/bin:/bin HOME=/home/agent-admin \
  bash -c 'cd ~; set -a; . /etc/default/agent-app; set +a; exec setsid /opt/agent-app/bin/agent-app-linux-x86'
```

터미널 2에서 0단계의 `B` 함수를 정의한 뒤, 시연용 Agent의 PID를 기록하고 LISTEN을 확인합니다.

```bash
DEMO_AGENT_PIDS=$(B pgrep -u agent-admin -f '^/opt/agent-app/bin/agent-app-linux-x86' | tr -d '\r' | tr '\n' ' ')
echo "시연용 Agent PID: $DEMO_AGENT_PIDS"
B ss -ltnp 'sport = :15034'
```

확인할 것:
- 환경변수 5개와 `AGENT_PROCESS_PATTERN`, `AGENT_KEY_PATH`가 **디렉터리** 경로라는 점
- 키 파일은 `root:agent-core 640`(키 내용은 출력하지 않음)
- Boot Sequence `[1/5]~[5/5]` 모두 `[OK]` → `Agent READY`
- Agent 프로세스 2개(부모·자식)와 `0.0.0.0:15034` LISTEN, 소켓 소유 PID가 그중 하나

설명 포인트: 과제 설명의 키 파일 경로를 제공 Agent가 거부한 기록은 [수행 내역서 §3](b4-1-final-evidence.md#3-공식-설명과-제공-agent의-차이-증빙으로-보존)에 있습니다.

근거 화면: [S4 환경변수·키 파일](evidence/screenshots/S4-env-key-2026-11-17.png) · [S5-A Boot Sequence](evidence/screenshots/S5-A-agent-boot-2026-11-17.png) · [S5-B LISTEN](evidence/screenshots/S5-B-agent-listen-2026-11-17.png)

## 5. 정상·장애 상태의 `monitor.sh`

터미널 2에서 `agent-admin` 소유의 임시 디렉터리를 만들고, 생성에 성공하면 이어서 점검을 실행합니다. **[상태 변경: 임시 디렉터리·로그 생성]**

```bash
DEMO_DIR=$(B runuser -u agent-admin -- mktemp -d /tmp/b4-peer-review.XXXXXX)
B runuser -u agent-admin -- env -i PATH=/usr/bin:/bin MONITOR_LOG_FILE="${DEMO_DIR:?}/monitor.log" \
  /opt/agent-app/bin/monitor.sh; echo "MONITOR_EXIT=$?"
```

4단계에서 직접 실행한 시연용 Agent만, 기록해 둔 PID로 종료합니다. 시연 전부터 실행 중이던 Agent는 이 단계를 건너뜁니다. **[상태 변경: 시연용 Agent 종료]**

```bash
B sh -c "kill -TERM ${DEMO_AGENT_PIDS:?}"
B pgrep -af '^/opt/agent-app/bin/agent-app-linux-x86'
B ss -Hltn 'sport = :15034'
```

두 조회 명령의 출력이 모두 비면 같은 터미널에서 점검을 다시 실행하고 기록을 확인합니다. 기존 Agent를 유지한 경우에는 다시 `HEALTHY`가 나오며, 이 블록은 임시 로그 정리용으로만 사용합니다. **[상태 변경: 임시 로그 추가·정리]**

```bash
B runuser -u agent-admin -- env -i PATH=/usr/bin:/bin MONITOR_LOG_FILE="${DEMO_DIR:?}/monitor.log" \
  /opt/agent-app/bin/monitor.sh; echo "MONITOR_EXIT=$?"
B cat "${DEMO_DIR:?}/monitor.log"
B runuser -u agent-admin -- rm -- "${DEMO_DIR:?}/monitor.log"
B runuser -u agent-admin -- rmdir -- "$DEMO_DIR"
```

확인할 것:
- 실행 중: `OK PROCESS`, `OK PORT … owner pid=[…] matches`, `SUMMARY result=HEALTHY exit=0`, `MONITOR_EXIT=0`
- 종료 후: `FAIL PROCESS`, `FAIL PORT tcp/15034 not LISTEN`, `SUMMARY result=UNHEALTHY exit=1 fail=2`, `MONITOR_EXIT=1`
- 두 경우 모두 `FIREWALL`·`CPU`·`MEM`·`DISK`는 독립적으로 판정됨
- 임시 로그에는 실행마다 공식 형식 한 줄, Agent PID를 확인하지 못한 실행은 `PID:N/A`

설명 포인트(README §3): PID 대조를 하는 이유, `WARNING`과 `FAIL`의 차이, 종료 코드 우선순위(1 > 2 > 0), 임계값을 반올림 전 값으로 비교하는 이유. 운영 방화벽은 끄지 않으므로 UFW 비활성 `WARNING`은 [monitor 기록 작업 19](b4-1-monitor.md#작업-19-ufw-상태-점검과-최소-권한)의 테스트 Machine 검증으로 설명합니다.

근거 화면: [S6-A HEALTHY](evidence/screenshots/S6-A-monitor-healthy-2026-11-18.png) · [S6-B UNHEALTHY](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png) · [S7 임계값 시험](evidence/screenshots/README.md#s7--자원-사용률임계값-2026-11-18)

## 6. cron과 로그 관리

```bash
B systemctl is-active cron
B crontab -u agent-admin -l
B stat -c '%U:%G %a %s' /var/log/agent-app/monitor.log
B wc -l /var/log/agent-app/monitor.log; sleep 70; B wc -l /var/log/agent-app/monitor.log
B tail -n 3 /var/log/agent-app/monitor.log
B cat /etc/logrotate.d/agent-app
B logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|considering|needs? rotating'
B systemctl is-active logrotate.timer
B systemctl list-timers logrotate.timer --no-pager
```

확인할 것:
- cron `active`, `agent-admin` crontab에 `* * * * * MONITOR_TRIGGER=cron /opt/agent-app/bin/monitor.sh …`
- `monitor.log`는 `agent-admin:agent-core 660`, 최근 줄이 약 1분 간격의 공식 형식
- 수동 점검과 로그 순환이 없는 70초 구간에 줄 수가 1 이상 증가
- logrotate 정책 `size 9M`·`rotate 9`, `logrotate -d`(시험 모드, 파일 변경 없음)가 `9437184 bytes (9 rotations)`을 인식, 타이머 active

운영 로그는 최근 줄로 형식을 확인합니다. 9 MiB를 고른 이유와 순환 실측은 아래 문서를 참고합니다. [README §4.4](../README.md#44-로그-순환-정책) · [로그 순환 기록](b4-1-log-rotation.md)

근거 화면: [S8 운영 로그](evidence/screenshots/S8-monitor-log-2026-11-18.png) · [S9 cron](evidence/screenshots/S9-cron-2026-11-18.png) · [S10-A 정책·타이머](evidence/screenshots/S10-A-logrotate-config-2026-11-18.png) · [S10-B 검증](evidence/screenshots/S10-B-logrotate-verification-2026-11-18.png)

## 7. 재현 가능한 환경 구축

```bash
scripts/bootstrap-orbstack.sh check --no-run
```

확인할 것:
- 단계별 `[OK  ]` 13개와 `== check: ok=13 diff=0 (agent: PENDING)`
- `agent` 단계의 `[PEND]`는 제공 Agent가 저장소에 없고 수동 배치 대상이라는 안내이며 실패가 아님

새 Machine 구축은 `scripts/bootstrap-orbstack.sh all`로 실행합니다. **[상태 변경: Machine 생성·설정]** 기존 Machine에서 차이가 확인되면 `scripts/bootstrap-orbstack.sh apply --allow-existing`으로 복구합니다. **[상태 변경: 설정 적용]**

새 Machine `b4-recovery-test`의 재구축과 두 번째 `apply`의 `changed=0`은 기록으로 보여 줍니다. [복구 자동화 문서](b4-1-recovery.md) · [수행 내역서 §2.12](b4-1-final-evidence.md#212-환경-복구-자동화--pass)

## 시연에서 다루지 않는 것

- 보너스 과제(`report.sh`, 7일 압축·30일 삭제)는 수행하지 않았습니다.
- 운영 Machine의 방화벽을 끄거나 로그를 강제 순환하지 않습니다. 해당 동작은 테스트 Machine 기록으로 설명합니다.
- `agent-*` 계정의 SSH 로그인은 구성하지 않았습니다(비밀번호 잠금, SSH 키 없음).
- 기술 검증 PASS는 기록된 실측 결과이며, 공식 원문 최종 대조·제출·공식 평가 결과를 뜻하지 않습니다.
