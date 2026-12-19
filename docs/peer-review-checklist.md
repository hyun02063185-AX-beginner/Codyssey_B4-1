# B4-1 동료평가 확인 항목 답변

동료평가 평가 항목 1~4의 문항 19개에 대한 답변입니다. 문항마다 [동료평가 시연 안내서](peer-review.md)의 어느 STEP에서 보여 주고 [미션 스토리][story]의 어느 장면으로 설명하는지 함께 적었습니다.

- 항목 1은 요구사항을 실제로 보여 주는 문항이고, 항목 2~4는 설계 이유와 운영 판단을 설명하는 문항입니다.
- 명령의 `B`는 시연 안내서 STEP 0에서 선언한 함수(`orb -m "$MACHINE" sudo …`)입니다. 명령어와 옵션의 뜻은 [명령어 해설](peer-review-command-guide.md)에 있습니다.
- 항목 4는 시연할 명령이 없는 설명형 문항입니다.

## 한눈에 보기

| 문항 | 내용 | 시연 | 미션 스토리 |
|---|---|---|---|
| [1-1](#q1-1) | SSH 포트 20022, Root 원격 접속 차단 | STEP 1 | [2/13][scene2] |
| [1-2](#q1-2) | 방화벽 활성화, 20022/tcp·15034/tcp만 허용 | STEP 2 | [3/13][scene3] |
| [1-3](#q1-3) | agent-admin/dev/test 계정, agent-common/core 그룹 | STEP 3 | [4/13][scene4] |
| [1-4](#q1-4) | Boot Sequence 5단계 `[OK]`, `Agent READY` | STEP 6 | [7/13][scene7] |
| [1-5](#q1-5) | 프로세스·포트 점검, 비정상 시 exit 1 | STEP 7·전체 정리 | [8/13][scene8] |
| [1-6](#q1-6) | `monitor.log` 지정 포맷 누적 기록 | STEP 9 | [10/13][scene10] |
| [1-7](#q1-7) | cron 매분 실행으로 로그 자동 증가 | STEP 10 | [11/13][scene11] |
| [1-8](#q1-8) | 로그 용량 관리 10MB/10개 설정과 동작 | STEP 11 | [12/13][scene12] |
| [2-1](#q2-1) | 프로세스·포트 확인 명령과 선택 이유 | STEP 6·7 | [8/13][scene8] |
| [2-2](#q2-2) | CPU/MEM/DISK 추출 방식, 로그 포맷을 고정한 이유 | STEP 7·9 | [9/13][scene9]·[10/13][scene10] |
| [2-3](#q2-3) | 소유자(agent-dev)와 실행자(agent-admin, cron) 권한 정책 | STEP 7 | [4/13][scene4] |
| [2-4](#q2-4) | 용량 기반 로그 관리 구현 방식 | STEP 11 | [12/13][scene12] |
| [3-1](#q3-1) | SSH 포트 변경·Root 차단의 위협 모델 | STEP 1 | [2/13][scene2] |
| [3-2](#q3-2) | api_keys·로그를 agent-core로 제한한 이유(최소 권한) | STEP 4 | [5/13][scene5] |
| [3-3](#q3-3) | 경고만 하고 종료하지 않는 항목을 분리한 이유 | STEP 8 | [9/13][scene9] |
| [3-4](#q3-4) | `>`와 `>>`의 차이, 누적에 `>>`가 필요한 이유 | STEP 9 | [10/13][scene10] |
| [4-1](#q4-1) | 대상이 웹서버로 바뀔 때 바꿀 점(프로세스/포트/로그/임계값) | 설명 (STEP 5 참고) | [6/13][scene6] |
| [4-2](#q4-2) | 프로세스는 살아 있는데 포트가 안 열릴 때 | 설명 (STEP 2·6 참고) | [3/13][scene3] |
| [4-3](#q4-3) | 로그 급증으로 디스크가 찰 때 단기·중기 대응 | 설명 (STEP 11 참고) | [12/13][scene12] |

## 항목 1. 요구사항 구현 확인

<a id="q1-1"></a>

### 1-1. SSH 포트 변경과 Root 원격 접속 차단

> SSH 포트가 20022로 변경되었고, Root 원격 접속이 차단되었는가?

**시연** · STEP 1

```bash
B sshd -T | grep -E '^(port|permitrootlogin) '
nc -zv -G 3 "${MACHINE}.orb.local" 20022
B ss -tlnp | grep sshd        # 리스닝을 물어보면 추가로 실행
```

**답변** · 네. SSH 포트는 20022로 바꾸고 root 원격 로그인은 `PermitRootLogin no`로 막았습니다. 기본 설정 파일은 고치지 않고 `/etc/ssh/sshd_config.d/10-b4-mission.conf` 조각 파일에 두었습니다. 포트를 한 곳에서만 관리하려고 `ssh.socket`은 끄고 `ssh.service`를 상시 실행합니다.

1. 적용값: `sshd -T` → `port 20022`, `permitrootlogin no`
2. 리스닝: `ss -tlnp` → `0.0.0.0:20022`, `[::]:20022` LISTEN, 22번 없음
3. 실제 접속: Mac에서 20022는 연결되고 OpenSSH 배너가 응답, 22는 연결 실패. root에 키를 등록해도 `ROOT LOGIN REFUSED`로 거부

**증거** · [SSH·방화벽 문서 §1](b4-1-ssh-firewall.md#1-ssh-포트-20022와-root-원격-로그인-차단)(`ss -tulnp` 원문), [config/sshd-b4-mission.conf](../config/sshd-b4-mission.conf), [11월 13일 회귀 기록](evidence/task21-b4-lab-regression.txt) `## OS/SSH`, [화면 S1](evidence/screenshots/S1-ubuntu-ssh-2026-11-14.png)·[TCP 연결 시험](evidence/screenshots/S1-S2-tcp-connect-2026-11-14.png)

<a id="q1-2"></a>

### 1-2. 방화벽 활성화와 허용 포트

> 방화벽이 활성화되어 있고(택1: UFW 또는 firewalld), 20022/tcp와 15034/tcp만 허용되는가?

**시연** · STEP 2 · `B ufw status verbose`

**답변** · 네. UFW를 선택해 들어오는 연결은 기본 차단, 나가는 연결은 허용으로 두고 TCP 20022(SSH)와 15034(Agent)만 허용했습니다. 원격 관리 중 스스로 접속을 끊지 않도록 20022 허용 규칙을 먼저 넣은 뒤 방화벽을 켰습니다.

- `Status: active`, `Default: deny (incoming), allow (outgoing)`, 허용 규칙 4줄(20022·15034 각각 IPv4·IPv6)
- Mac에서 시험하면 20022는 열리고 22·15035는 timeout입니다. 15034는 Agent가 꺼져 있으면 refused, 켜져 있으면 연결됩니다.

**증거** · [화면 S2](evidence/screenshots/S2-ufw-2026-11-14.png), 회귀 기록 `## UFW`

<a id="q1-3"></a>

### 1-3. 계정과 그룹 구성

> agent-admin/dev/test 계정과 agent-common/core 그룹이 요구사항대로 구성되어 있는가?

**시연** · STEP 3 · `B getent group agent-common agent-core`

**답변** · 네. 역할별로 세 계정과 두 그룹을 만들었습니다.

| 계정 | uid | 역할 | agent-common | agent-core |
|---|---|---|---|---|
| agent-admin | 1000 | 운영, cron 실행 | 소속 | 소속 |
| agent-dev | 1001 | 개발, `monitor.sh` 소유 | 소속 | 소속 |
| agent-test | 1002 | QA·테스트 | 소속 | 아님 |

결과는 `agent-common:agent-admin,agent-dev,agent-test`, `agent-core:agent-admin,agent-dev`입니다. 세 계정 모두 sudo가 없고, 예외로 agent-admin만 `/usr/sbin/ufw status` 한 명령을 허용했습니다([3-3](#q3-3)).

**증거** · [화면 S3-A](evidence/screenshots/S3-A-users-groups-2026-11-16.png), 회귀 기록 `## accounts`·`## sudo`

<a id="q1-4"></a>

### 1-4. Boot Sequence 5단계와 Agent READY

> 앱이 Boot Sequence 5단계 [OK]를 통과하고 "Agent READY"가 출력되는가?

**시연** · STEP 6 · 터미널 1 `./scripts/demo-agent.sh --machine "$MACHINE" start`, 터미널 2 `… status`

**답변** · 네. 제공 Agent를 root가 아닌 agent-admin 계정으로 실행했고, 5단계가 모두 `[OK]`인 뒤 `Agent READY`가 나왔습니다.

```text
[1/5] Checking User Account               [OK]   ... Running as service user 'agent-admin' (uid=1000)
[2/5] Verifying Environment Variables     [OK]   ... All required Envs correct
[3/5] Checking Required Files             [OK]   ... Verified 'secret.key' with correct key string.
[4/5] Checking Port Availability          [OK]
[5/5] Verifying Log Permission            [OK]
All Boot Checks Passed!
Agent READY
```

`status`에서 `0.0.0.0:15034` LISTEN과 소켓 소유 PID(자식 프로세스)가 Agent 프로세스 목록에 있는 것을 확인합니다. 과제 설명은 `AGENT_KEY_PATH`를 파일 경로로 적었지만, 제공 Agent는 2단계에서 이를 거부하고 디렉터리 `/opt/agent-app/api_keys`와 그 안의 `secret.key`를 요구했습니다. 세 번 시도한 기록을 남기고 실행 파일의 검증을 기준으로 삼았습니다.

**증거** · [화면 S5-A](evidence/screenshots/S5-A-agent-boot-2026-11-17.png)·[S5-B](evidence/screenshots/S5-B-agent-listen-2026-11-17.png), [11월 14일 회귀 기록](evidence/task22-closeout-regression.txt) `## agent run`, [수행 내역서 §3](b4-1-final-evidence.md#3-공식-설명과-제공-agent의-차이-증빙으로-보존)

<a id="q1-5"></a>

### 1-5. 프로세스·포트 점검과 비정상 시 exit 1

> monitor.sh가 프로세스/포트 상태를 점검하고, 비정상 상태에서 exit 1로 종료되는가?

**시연** · STEP 7(`monitor_demo`, 정상) → 전체 정리(Agent 종료 후 `monitor_demo`, 장애)

**답변** · 네. `monitor.sh`는 Agent 프로세스와 TCP 15034 LISTEN을 확인하고, 하나라도 실패하면 exit 1로 끝납니다. 프로세스와 포트를 따로 보면 각각 놓치는 경우가 있어서 두 결과를 서로 대조합니다.

- 프로세스만 보면: Agent는 떠 있지만 포트를 못 연 상태를 정상으로 봅니다.
- 포트만 보면: 다른 프로그램이 15034를 잡고 있어도 정상으로 봅니다.

그래서 `pgrep`으로 찾은 Agent PID 목록 안에 `ss`가 보여 주는 LISTEN 소켓의 소유 PID가 있을 때만 OK입니다. 종료 코드는 0 정상, 1 서비스 장애, 2 점검 도구 자체 오류이고, 1과 2가 겹치면 1을 우선합니다.

| 상황 | PROCESS | PORT | 결과 |
|---|---|---|---|
| Agent 실행 중 (S6-A) | OK pid=[180046 180047] | OK 소유 PID 180047 | HEALTHY · exit 0 |
| Agent 종료 후 (S6-B) | FAIL | FAIL 15034 LISTEN 없음 | UNHEALTHY · exit 1 |

전체 정리의 `FAIL`·`UNHEALTHY`·`MONITOR_EXIT=1`은 실습 실패가 아니라 장애 감지 시험의 기대 결과입니다.

**증거** · [화면 S6-A](evidence/screenshots/S6-A-monitor-healthy-2026-11-18.png)·[S6-B](evidence/screenshots/S6-B-monitor-unhealthy-2026-11-18.png), [bin/monitor.sh](../bin/monitor.sh)

<a id="q1-6"></a>

### 1-6. monitor.log 지정 포맷 누적 기록

> /var/log/agent-app/monitor.log가 지정 포맷으로 누적 기록되는가?

**시연** · STEP 9 · 운영 로그를 `less`, `tail -n 10`, `wc -l`, `ls -lh`로 조회

**답변** · 네. 로그 파일은 `/var/log/agent-app/monitor.log`(`agent-admin:agent-core 660`)이고, 실행 한 번에 정확히 한 줄을 지정 포맷으로 덧붙입니다.

```text
[YYYY-MM-DD HH:MM:SS] PID:<숫자|N/A> CPU:<n>% MEM:<n>% DISK_USED:<n>%
[2026-11-18 16:20:45] PID:180047 CPU:4.2% MEM:4.0% DISK_USED:0.2%
[2026-11-18 16:25:33] PID:N/A CPU:0.0% MEM:3.3% DISK_USED:0.2%
```

`PID:N/A`는 그 실행에서 Agent PID를 확인하지 못했다는 뜻이며 값을 추측해 채우지 않습니다. 수동 점검은 운영 로그를 건드리지 않도록 별도 시연용 로그(`DEMO_LOG`)에 기록하고, STEP 9에서는 cron이 쌓은 운영 로그를 읽기만 합니다. 포맷을 이렇게 고정한 이유는 [2-2](#q2-2)에 있습니다.

**증거** · [화면 S8](evidence/screenshots/S8-monitor-log-2026-11-18.png)

<a id="q1-7"></a>

### 1-7. cron 매분 실행과 로그 자동 증가

> cron 매분 실행으로 monitor.log가 자동 증가하는가?

**시연** · STEP 10 · `B crontab -u agent-admin -l`, `B tail -n 10 "$MONITOR_LOG"`로 누적 기록의 시각 간격 확인

**답변** · 네. agent-admin의 crontab에 매분 실행을 등록했습니다. root crontab은 쓰지 않습니다.

```text
$ B crontab -u agent-admin -l
* * * * * MONITOR_TRIGGER=cron /opt/agent-app/bin/monitor.sh >/dev/null 2>&1
```

시연에서는 누적 기록의 시각이 약 1분 간격인지로 자동 실행을 확인합니다. 상세 검증에서는 같은 inode의 로그에서 줄 수가 1분에 한 줄씩 느는지 확인했습니다([명령](peer-review-details.md#6-cron과-로그-관리)). 11월 13일에는 63초 사이 2319줄에서 2320줄로, 11월 14일에는 3058줄에서 3060줄로 늘었고 최근 줄 시각이 매분 `HH:MM:02`였습니다. cron은 로그인 셸 설정을 읽지 않으므로 `monitor.sh`가 `/etc/default/agent-app`을 직접 읽고 `PATH`도 고정합니다. Agent가 종료돼도 cron은 계속 실행되므로 `PID:N/A` 줄이 기록될 수 있습니다.

**증거** · [config/crontab-agent-admin.example](../config/crontab-agent-admin.example), [화면 S9](evidence/screenshots/S9-cron-2026-11-18.png), 11월 14일 회귀 기록 `## cron + log`

<a id="q1-8"></a>

### 1-8. 로그 용량 관리 10MB/10개 설정과 동작

> monitor.log 용량 관리(10MB/10개)가 설정되어 있고 동작을 설명할 수 있는가?

**시연** · STEP 11 · `B logrotate -d …`, `B systemctl list-timers logrotate.timer --no-pager`, `./scripts/demo-logrotate.sh`(테스트 로그의 실제 순환)

**답변** · 네. 정책은 파일당 최대 10MB, 최대 10개입니다. 구현은 10MB를 넘지 않도록 9 MiB(9,437,184 B)에서 순환하고, 활성 파일 1개와 보관본 9개를 유지합니다(`size 9M`, `rotate 9`).

동작 순서는 다음과 같습니다.

1. systemd `logrotate.timer`가 하루 한 번 logrotate를 실행합니다.
2. `monitor.log`가 9 MiB 이상이면 `monitor.log.8`→`.9`, …, `monitor.log`→`.1` 순으로 이름을 한 칸씩 밀고, 기존 `.9`는 삭제합니다.
3. 빈 `monitor.log`를 `agent-admin:agent-core 0660`으로 새로 만들고, 다음 cron 실행부터 새 파일에 기록합니다.

- 9 MiB로 정한 이유: 검사가 하루 한 번뿐이라 그 사이 로그가 더 자랍니다. 하루 증가량 약 90~105 KB를 더해도 순환 직전 크기가 약 9.54 MB로, 10,000,000 B와 10 MiB 둘 다보다 작습니다. 그냥 `size 10M`(10,485,760 B)으로 하면 10MB를 10진수로 읽었을 때 이미 넘습니다.
- 한계: 하루 한 번 검사라서 엄격한 실시간 상한은 아닙니다.
- 검증: 시험 Machine에서 9,437,183 B는 순환하지 않고 9,437,184 B부터 순환했으며, 14번 연속 순환한 뒤에도 파일은 10개를 넘지 않았습니다. 운영 로그는 임계값의 약 3%라 아직 순환되지 않았고, 강제 순환은 하지 않았습니다.

**증거** · [config/etc-logrotate.d-agent-app](../config/etc-logrotate.d-agent-app), [화면 S10-A](evidence/screenshots/S10-A-logrotate-config-2026-11-18.png)·[S10-B](evidence/screenshots/S10-B-logrotate-verification-2026-11-18.png), [로그 순환 기록](b4-1-log-rotation.md)

## 항목 2. 구현 방식 설명

<a id="q2-1"></a>

### 2-1. 프로세스 식별·포트 확인 명령과 선택 이유

> monitor.sh에서 프로세스 식별(pgrep/ps 등)과 포트 확인(ss/netstat 등)에 사용한 명령과 선택 이유를 설명할 수 있는가?

**시연** · STEP 6 `status`(내부에서 `pgrep -af`, `ss -Hltnp 'sport = :15034'` 사용), STEP 7

**답변** · 프로세스는 `pgrep -f`, 포트는 `ss`로 확인합니다.

| 목적 | 선택 | 대안 | 선택 이유 |
|---|---|---|---|
| 프로세스 | `pgrep -f '^/opt/agent-app/bin/agent-app-linux-x86'` | `ps aux \| grep` | PID만 바로 돌려줘 파싱이 필요 없고, grep 자신이 검색 결과에 섞이지 않습니다. 패턴을 명령줄 맨 앞에 고정해 `sudo`·`runuser`처럼 경로를 인수로만 가진 프로세스는 제외합니다. |
| 포트 | `ss -ltnp` | `netstat -tlnp` | `ss`는 Ubuntu 기본 iproute2에 들어 있고, `netstat`은 더 이상 기본 설치되지 않는 net-tools에 속합니다. `ss`는 커널에서 바로 읽어 빠르고, `-p`로 소켓 소유 PID까지 보여 줘 [1-5](#q1-5)의 PID 대조가 가능합니다. |

프로세스 패턴은 코드에 쓰지 않고 `/etc/default/agent-app`의 `AGENT_PROCESS_PATTERN`에서 읽습니다. 점검 대상이 바뀌어도 스크립트를 고칠 필요가 없게 하려는 것입니다([4-1](#q4-1)).

**증거** · [bin/monitor.sh](../bin/monitor.sh)의 필수 명령 확인(`ss pgrep df awk date sleep`), [config/etc-default-agent-app.example](../config/etc-default-agent-app.example)

<a id="q2-2"></a>

### 2-2. CPU/MEM/DISK 추출 방식과 로그 포맷을 고정한 이유

> CPU/MEM/DISK 값을 어떤 방식으로 추출/파싱했고, 로그 포맷을 왜 그 형태로 고정했는지 설명할 수 있는가?

**시연** · STEP 7 출력의 `CPU`·`MEM`·`DISK` 줄, STEP 9의 운영 로그

**답변** · 세 값 모두 리눅스가 제공하는 원천 데이터를 `awk`로 직접 계산합니다.

- CPU: `/proc/stat`의 `cpu` 줄을 1초 간격으로 두 번 읽어 차이를 씁니다. 사용률 = (전체 증가분 − 유휴 증가분) ÷ 전체 증가분 × 100, 유휴 = idle + iowait입니다. 한 번만 읽으면 부팅 이후 평균이 나오므로 두 번 읽습니다.
- MEM: `/proc/meminfo`에서 (MemTotal − MemAvailable) ÷ MemTotal × 100입니다. MemFree가 아니라 MemAvailable을 써서, 언제든 비울 수 있는 캐시를 사용 중으로 세지 않습니다.
- DISK: `df -Pk /`의 사용량 ÷ (사용량 + 남은 용량) × 100입니다. `-P`는 장치 이름이 길어도 한 줄로 출력하게 해 파싱이 깨지지 않게 합니다. `df`의 Use%와 같은 기준이며 반올림 전 값을 씁니다.

`top`·`free`처럼 사람이 읽는 화면 출력을 자르지 않은 이유는, 그런 출력은 버전·언어 설정에 따라 열 위치가 바뀌기 때문입니다. 스크립트 시작에서 `LC_ALL=C`로 고정해 숫자 형식도 일정하게 했습니다.

로그 포맷을 `[시각] PID:… CPU:…% MEM:…% DISK_USED:…%` 한 줄로 고정한 이유는 다음과 같습니다.

1. 기계가 읽기 쉽습니다. 실행 한 번이 한 줄이고 필드 순서가 같아서 `grep`·`awk`로 기간별 평균·최대를 바로 뽑을 수 있습니다(보너스 `report.sh`가 이 구조를 전제로 함).
2. 시간 순 추적이 됩니다. 맨 앞 시각으로 정렬·구간 검색이 되고, PID가 바뀐 지점에서 재시작을 알 수 있습니다.
3. 역할을 나눴습니다. OK·WARNING·FAIL 같은 판정은 화면에, 추세를 볼 숫자만 로그에 남겨 줄 수가 실행 수와 정확히 같습니다.
4. 안전합니다. 정해진 필드만 쓰므로 `AGENT_KEY_PATH` 같은 비밀 관련 값이 로그에 들어갈 수 없고, 측정하지 못한 값은 `N/A`로 남겨 추측값이 섞이지 않습니다.

**증거** · [화면 S7-B~S7-E](evidence/screenshots/README.md#s7--자원-사용률임계값-2026-11-18), [bin/monitor.sh](../bin/monitor.sh) D. Resources 부분

<a id="q2-3"></a>

### 2-3. 소유자와 실행자 권한 정책

> 소유자(agent-dev)와 실행자(agent-admin, cron) 권한 정책을 어떻게 만족시켰는지(소유/그룹/권한) 설명할 수 있는가?

**시연** · STEP 7 · `B stat -c '%U:%G %a %n' /opt/agent-app/bin/monitor.sh`

**답변** · 소유자는 agent-dev, 그룹은 agent-core, 권한은 `750`으로 두고, cron은 agent-core 그룹에 속한 agent-admin 계정으로 실행합니다.

| 계정 | 권한 출처 | 읽기 | 쓰기 | 실행 |
|---|---|---|---|---|
| agent-dev | 소유자 rwx | 가능 | 가능 | 가능 |
| agent-admin | agent-core 그룹 r-x | 가능 | 불가 | 가능 (cron 실행) |
| agent-test | 기타 --- | 불가 | 불가 | 불가 (`Permission denied`) |

- 작성자(dev)만 고칠 수 있고, 운영자(admin)는 실행만 할 수 있게 역할을 나눴습니다. 운영 계정이 스크립트를 바꿔 점검 결과를 조작할 수 없습니다.
- cron은 `agent-admin`의 crontab에 등록해 root가 아닌 일반 계정으로 실행합니다.
- 실행자가 결과를 써야 하는 `monitor.log`는 `agent-admin:agent-core 660`, 로그 디렉터리는 `root:agent-core 2770`이라 agent-admin이 기록할 수 있습니다.
- 배포는 `install -o agent-dev -g agent-core -m 0750`으로 하고, 배포본이 저장소 원본과 같은지 `cmp`로 확인했습니다(`IDENTICAL`).

**증거** · `agent-dev:agent-core 750`, [화면 S6-A](evidence/screenshots/S6-A-monitor-healthy-2026-11-18.png), [화면 S9](evidence/screenshots/S9-cron-2026-11-18.png)

<a id="q2-4"></a>

### 2-4. 용량 기반 로그 관리 구현 방식

> 용량 기반 로그 관리(10MB/10개)를 어떤 방식(logrotate/스크립트)으로 구현했는지 설명할 수 있는가?

**시연** · STEP 11 · `logrotate -d`로 운영 정책을 검증하고, `demo-logrotate.sh`로 테스트 로그의 실제 순환을 확인합니다.

**답변** · 스크립트에 직접 구현하지 않고 Ubuntu 기본 logrotate를 썼습니다. 설정 파일은 `/etc/logrotate.d/agent-app`입니다.

```text
/var/log/agent-app/monitor.log {
    su agent-admin agent-core
    size 9M
    rotate 9
    create 0660 agent-admin agent-core
    missingok
    notifempty
    nocompress
}
```

- logrotate를 고른 이유: 이미 검증된 도구이고 systemd `logrotate.timer`가 하루 한 번 실행해 줍니다. 순환 로직을 `monitor.sh`에 넣으면 점검 스크립트가 무거워지고, 매분 실행마다 파일 크기를 재고 이름을 바꾸는 코드가 버그가 생길 곳이 됩니다.
- rename + create를 고른 이유: copytruncate는 복사와 비우기 사이에 쓴 줄을 잃을 수 있습니다. `monitor.sh`는 한 줄을 쓸 때만 파일을 열고 바로 닫으므로 이름을 바꿔도 다음 실행이 새 파일에 씁니다.
- `su agent-admin agent-core`: 로그 디렉터리가 root가 아닌 그룹에 쓰기 권한이 있어서, 이 설정이 없으면 logrotate가 순환을 거부합니다.
- `missingok`·`notifempty`: 파일이 없거나 비어 있으면 오류 없이 넘어갑니다.

시험 Machine에서 `monitor.sh`를 30번 연속 실행하는 동안 순환이 3번 일어났고 기록은 정확히 30줄 늘었습니다(손실 0). 크기 기준을 9 MiB로 정한 이유는 [1-8](#q1-8)에 있습니다.

**증거** · [config/etc-logrotate.d-agent-app](../config/etc-logrotate.d-agent-app) 주석, [로그 순환 기록](b4-1-log-rotation.md)

## 항목 3. 보안·운영 설계 이유

<a id="q3-1"></a>

### 3-1. SSH 포트 변경과 Root 차단의 위협 모델

> SSH 포트 변경과 Root 접속 차단이 왜 보안에 효과적인지 위협 모델 관점에서 설명할 수 있는가?

**시연** · STEP 1 결과를 보여 준 뒤 [미션 스토리 2/13][scene2]의 "포트 변경의 의미와 한계"로 설명

**답변** · 두 설정은 막는 위협이 다릅니다. 포트 변경은 자동 공격의 양을 줄이고, root 차단은 뚫렸을 때의 피해를 줄입니다.

| 설정 | 막는 위협 | 효과 | 한계 |
|---|---|---|---|
| 포트 22 → 20022 | 인터넷 전체를 22번으로 훑는 자동 스캐너와 비밀번호 대입 공격(브루트포스) | 무차별 접속 시도와 인증 로그 소음이 크게 줄어 진짜 이상 징후가 잘 보입니다 | 포트 스캔 한 번이면 20022도 찾습니다. 숨기는 효과일 뿐 근본 대책은 아닙니다 |
| `PermitRootLogin no` | 어느 서버에나 있는 계정 이름 root를 노린 대입 공격 | 공격자가 계정 이름까지 맞혀야 합니다. 뚫려도 일반 계정 권한에서 멈추고, sudo를 거치므로 누가 무엇을 했는지 기록이 남습니다 | 일반 계정 비밀번호가 약하면 여전히 위험합니다 |

그래서 이 두 설정은 출발점이고 방화벽([1-2](#q1-2))과 최소 권한 계정([3-2](#q3-2))이 함께 있어야 합니다. 다음 단계로는 키 인증만 허용(`PasswordAuthentication no`), 대입 시도 차단(fail2ban), 접속 가능 계정 제한(`AllowUsers`)이 있습니다. 이번 미션 범위에서는 적용하지 않았습니다.

**증거** · [SSH·방화벽 문서 §3 위협 모델](b4-1-ssh-firewall.md#3-위협-모델-포트-변경과-root-차단이-막는-것)

<a id="q3-2"></a>

### 3-2. api_keys와 로그 디렉터리를 agent-core로 제한한 이유

> api_keys와 로그 디렉토리를 agent-core로 제한한 이유를 "최소 권한 원칙"으로 설명할 수 있는가?

**시연** · STEP 4 · `getfacl`, agent-dev와 agent-test로 같은 `ls` 실행

**답변** · 최소 권한 원칙은 각 계정에 맡은 일에 꼭 필요한 권한만 주는 것입니다. API 키와 운영 로그가 필요한 일은 Agent 운영(admin)과 개발(dev)뿐이고, QA(test)는 업로드 파일만 다루면 됩니다. 그래서 키와 로그는 agent-core만, 업로드 파일은 agent-common 전체가 쓰도록 나눴습니다.

| 디렉터리 | 그룹 | 권한 | admin | dev | test |
|---|---|---|---|---|---|
| `upload_files` (공유) | agent-common | 2770 + ACL | 읽기·쓰기 | 읽기·쓰기 | 읽기·쓰기 |
| `api_keys` (보안) | agent-core | 2770 + ACL | 읽기·쓰기 | 읽기·쓰기 | 거부 |
| `/var/log/agent-app` (보안) | agent-core | 2770 + ACL | 읽기·쓰기 | 읽기·쓰기 | 거부 |

이렇게 나누면 얻는 것이 두 가지입니다.

- 피해 범위가 줄어듭니다. 테스트 계정이 탈취되거나 실수해도 키를 읽거나 로그를 지워 흔적을 없앨 수 없습니다.
- 관리가 쉬워집니다. 권한을 사람이 아니라 그룹에 줬기 때문에, 사람이 바뀌면 그룹 소속만 고치면 됩니다.

같은 원칙을 다른 곳에도 적용했습니다. agent-admin의 sudo는 `ufw status` 한 명령뿐이고, `monitor.sh`는 agent-admin이 실행만 할 수 있습니다([2-3](#q2-3)).

권한이 새 파일에도 유지되도록 세 가지 장치를 함께 썼습니다.

- `2770`: 소유자와 그룹만 읽기·쓰기·진입하고 나머지는 아무것도 못 합니다.
- setgid(앞자리 2): 안에 새로 만든 파일이 디렉터리 그룹을 물려받습니다.
- 기본 ACL: umask(보통 022)가 그룹 쓰기 권한을 지우는 문제를 막아 새 파일도 그룹이 계속 고칠 수 있습니다.

**증거** · [화면 S3-B1](evidence/screenshots/S3-B1-folder-permissions-2026-11-16.png)·[S3-B2](evidence/screenshots/S3-B2-acl-sudo-2026-11-16.png), 11월 14일 회귀 기록 `## RW matrix`

<a id="q3-3"></a>

### 3-3. 경고만 하고 종료하지 않는 항목을 분리한 이유

> "경고는 출력하되 종료하지 않는 항목"(방화벽 비활성/임계치 초과)을 분리한 운영상의 이유를 설명할 수 있는가?

**시연** · STEP 8 · `orb -m "$MACHINE" sudo -l -U agent-admin`, `MONITOR_MEM_WARN=1`로 점검해 `WARNING`과 `HEALTHY exit 0` 확인

**답변** · 종료 코드는 "Agent 서비스가 동작하는가"라는 한 가지 질문에만 답하게 했습니다. 방화벽 비활성과 자원 임계치 초과는 서비스가 멈춘 것이 아니라 주의가 필요한 상태입니다. 이것까지 exit 1로 만들면 종료 코드를 보고 경보를 보내는 자동화가 거짓 장애 경보를 내고, 경보가 잦으면 사람들이 진짜 장애 경보도 무시하게 됩니다.

| 점검 | 비정상일 때 판정 | 종료 코드 | 이유 |
|---|---|---|---|
| 프로세스·포트 | FAIL | 1 | 서비스가 실제로 응답하지 못합니다 |
| 방화벽 비활성 | WARNING | 영향 없음 | Agent는 정상 응답합니다. 보안 위험이라 사람이 확인해야 합니다 |
| CPU > 20%, MEM > 10%, DISK_USED > 80% | WARNING | 영향 없음 | 장애의 전조일 수 있지만 장애 자체는 아닙니다 |
| `ufw status` 권한 거부 | UNKNOWN | 영향 없음 | 확인하지 못한 것을 장애로 단정하지 않습니다 |

임계치 쪽은 실제 근거도 있습니다. 제공 Agent는 실행 중에 CPU 부하 단계와 메모리 사용량을 주기적으로 올렸다 내립니다(실행 로그 `Cycle: 0 -> 256MB/Lv10 -> 0`). 순간 사용률이 임계치를 넘는 일이 정상 동작 중에도 생기므로, 이를 장애로 처리하면 정상 서비스를 장애로 보고하게 됩니다.

`ufw status`는 root만 읽을 수 있습니다. 그래서 agent-admin에게 전체 sudo 대신 인수까지 정확히 `/usr/sbin/ufw status` 한 명령만 허용했고, `ufw disable` 등은 거부되는 것을 확인했습니다. 운영 Machine의 방화벽은 끄지 않고, 별도 시험 Machine에서 실제 `ufw disable` 후 `WARNING`과 `HEALTHY exit 0`을 확인했습니다.

알아 둘 한계: cron 실행은 화면 출력을 `/dev/null`로 버리므로, 자동 실행 중에 생긴 WARNING은 어디에도 남지 않습니다. 보완하려면 WARNING을 `logger`로 syslog에 남기면 됩니다.

**증거** · [config/sudoers-agent-admin-ufw-status](../config/sudoers-agent-admin-ufw-status), [monitor 기록 작업 19](b4-1-monitor.md#작업-19-ufw-상태-점검과-최소-권한), [화면 S7-C·S7-D](evidence/screenshots/README.md#s7--자원-사용률임계값-2026-11-18)

<a id="q3-4"></a>

### 3-4. `>`와 `>>`의 차이

> 리다이렉션 기호 > 와 >> 차이를 설명하고, 로그 누적에 >>가 필요한 이유를 설명할 수 있는가?

**시연** · STEP 9 · 운영 로그에 이전 기록이 지워지지 않고 차례로 쌓여 있는 것을 보여 줌

**답변** · `>`는 파일을 비운 뒤 새로 쓰고(덮어쓰기), `>>`는 기존 내용 끝에 이어 씁니다(덧붙이기).

```bash
echo "A" >  test.log   # 파일 내용: A
echo "B" >  test.log   # 파일 내용: B       (A가 사라짐)
echo "C" >> test.log   # 파일 내용: B, C    (끝에 추가)
```

`monitor.log`에 `>`를 쓰면 마지막 실행 한 줄만 남아 시간에 따른 추세를 볼 수 없고 장애 직전 기록도 사라집니다. 그래서 `monitor.sh`는 `>>`만 쓰고 파일을 비우는 코드가 없습니다. `>>`는 매번 파일 끝 위치에 쓰기 때문에, 동시에 20번 실행해도 20줄이 섞이지 않고 모두 온전히 기록됐습니다. 실행 전후 기존 로그 앞부분이 바이트 단위로 같다는 것도 확인했습니다.

**증거** · [bin/monitor.sh](../bin/monitor.sh)의 `>>"$LOG_FILE"`, [학습자료 6강](learning/06-resources-logging.md)

## 항목 4. 운영 확장 판단

<a id="q4-1"></a>

### 4-1. 모니터링 대상이 웹서버로 바뀔 때 바꿀 점

> 모니터링 대상이 웹 서버(Nginx 등)로 바뀐다면, monitor.sh에서 바꿔야 할 핵심 포인트(프로세스/포트/로그/임계값)를 설명할 수 있는가?

**시연** · 설명형. STEP 5의 `/etc/default/agent-app`을 보여 주며 "점검 대상은 이 파일의 값으로 분리돼 있다"고 설명

**답변** · 점검 대상은 환경변수로 분리해 두었으므로 기본 틀은 그대로 쓰고, 네 가지 기준을 바꿉니다. nginx를 예로 들면 다음과 같습니다.

| 핵심 포인트 | 지금 (제공 Agent) | 웹서버 (nginx 예) | 바꿀 곳 |
|---|---|---|---|
| 프로세스 | `^/opt/agent-app/bin/agent-app-linux-x86` | `^nginx: master process` | `/etc/default/agent-app`의 `AGENT_PROCESS_PATTERN` |
| 포트 | 15034 하나 | 80, 443 두 개 | `AGENT_PORT`를 여러 포트를 받도록 확장. LISTEN에 더해 `curl -fsS -o /dev/null http://127.0.0.1/`로 HTTP 응답도 점검 |
| 로그 | `/var/log/agent-app/` | `/var/log/nginx/access.log`, `error.log` | 디스크·로그 감시 대상 추가. nginx는 로그 파일을 계속 열어 두므로 순환 후 `postrotate`로 다시 열기 신호(USR1)를 보내야 함 |
| 임계값 | CPU 20%, MEM 10%, DISK 80% | 트래픽에 따라 정상 수준이 다름 | `MONITOR_CPU_WARN`·`MONITOR_MEM_WARN`·`MONITOR_DISK_WARN`을 평소 측정값 기준으로 다시 정함. 웹서버는 접속 로그가 트래픽만큼 늘어 DISK 기준이 특히 중요함 |

방화벽도 함께 바꿉니다. `ufw allow 80,443/tcp`로 새 포트를 열고 15034 규칙은 지웁니다.

주의: nginx master는 root로 실행됩니다. agent-admin이 `ss -p`를 실행하면 남의 소켓 소유 PID가 보이지 않아, 지금 로직은 PORT를 `PENDING`, 즉 exit 1로 판정합니다. 해결책은 sudoers에 `ss` 조회 한 줄을 허용하거나, PID 대조 대신 바인딩과 HTTP 응답으로 판정하는 것입니다.

<a id="q4-2"></a>

### 4-2. 프로세스는 살아 있는데 포트가 안 열리는 상황

> "프로세스는 살아있는데 포트가 안 열리는 상황"을 발견했다면, 원인 후보와 확인 순서를 설명할 수 있는가?

**시연** · 설명형. STEP 2(`ufw status`)와 STEP 6(`status`의 LISTEN 주소·소유 PID)을 이어서 보여 주고, [미션 스토리 3/13][scene3]의 "① 방화벽 허용 → ② 연결 대기" 두 단계 그림으로 설명

**답변** · "프로세스 있음"과 "밖에서 접속됨" 사이에는 세 겹이 있고, 서버 안쪽부터 하나씩 확인합니다.

| 순서 | 확인 | 명령 | 원인 후보 |
|---|---|---|---|
| 1 | 포트를 열었는가 | `ss -ltnp \| grep 15034` | 줄이 없으면 시작 점검 실패, 설정 오류(`AGENT_PORT`), 다른 프로그램이 포트 점유. Agent 출력의 `[FAIL]` 단계와 `agent_app.log`를 확인 |
| 2 | 어디에 열었는가 | 같은 출력의 주소 | `127.0.0.1:15034`면 서버 안에서만 접속됨. 요구사항은 `0.0.0.0:15034`. `[::]`만 있으면 IPv4 접속 여부 미확인 |
| 3 | 누가 열었는가 | 같은 출력의 `users:(…pid=…)` | 소유 PID가 Agent가 아니면 다른 프로그램이 포트를 잡은 것 |
| 4 | 방화벽이 통과시키는가 | `sudo ufw status` | 15034 허용 규칙이 없으면 밖에서만 막힘 |

밖에서 시험한 결과로도 구분할 수 있습니다. Mac에서 실측했을 때 방화벽이 허용하지 않은 15035는 응답 없이 timeout(UFW가 조용히 버림)이었습니다. 방화벽은 통과하지만 Agent가 꺼진 15034는 즉시 refused(받을 프로그램 없음)였습니다. 그래서 timeout이면 방화벽, refused면 바인딩이나 프로세스 쪽을 먼저 봅니다.

`monitor.sh`도 같은 기준으로 판정합니다. LISTEN이 없거나, 바인딩 주소가 `0.0.0.0`이 아니거나, 소유 PID가 Agent가 아니면 PORT를 `FAIL`로 판정합니다([README §3 포트 판정 표](../README.md#프로세스포트소켓-소유-pid를-함께-확인합니다)).

**증거** · [TCP 연결 시험 화면](evidence/screenshots/S1-S2-tcp-connect-2026-11-14.png), [화면 S5-B](evidence/screenshots/S5-B-agent-listen-2026-11-17.png)

<a id="q4-3"></a>

### 4-3. 로그 급증으로 디스크가 찰 위험이 있을 때

> 로그가 급증해 디스크가 가득 찰 위험이 있다면, 운영자가 취할 대응(단기/중기)을 설명할 수 있는가?

**시연** · 설명형. STEP 11의 정책을 보여 준 뒤 설명

**답변** · 단기에는 디스크를 지키고, 중기에는 원인과 정책을 고쳐 다시 생기지 않게 합니다.

**단기 (지금 디스크가 차고 있을 때)**

1. 원인 찾기: `df -h /`, `du -sh /var/log/* | sort -h`, `ls -lS /var/log/agent-app`
2. 증거 보존: 비우기 전에 급증 구간을 따로 복사하거나 압축해 원인 분석용으로 남깁니다.
3. 공간 확보: 프로그램이 열어 둔 로그를 `rm`으로 지우면 프로그램이 파일을 계속 잡고 있어 공간이 돌아오지 않습니다(`lsof +L1`로 확인). 대신 `sudo logrotate -f /etc/logrotate.d/agent-app`로 강제 순환하거나, 보관이 필요 없으면 `truncate -s 0`으로 비웁니다.

**중기 (재발 방지)**

- 원인 수정: 로그를 과하게 쓰는 프로세스, 너무 상세한 로그 수준, 반복되는 오류를 고칩니다.
- 정책 강화: 순환 검사를 하루 한 번에서 매시간으로 바꾸고 `maxsize`로 크기 상한을 걸며, 보관본은 `compress`로 압축합니다.
- 대상 확대: 지금 logrotate 설정은 `monitor.log`만 다룹니다. 같은 폴더의 `agent_app.log`(Agent 자체 로그)도 순환 대상에 넣어야 합니다. 실제 운영에서 급증할 가능성은 이쪽이 더 큽니다.
- 감시 추가: DISK_USED > 80% WARNING은 이미 있습니다. 여기에 로그 파일 크기·증가 속도 경고(예: 1시간에 1MB 이상), 마지막 기록 시각 점검, WARNING의 syslog 기록(`logger`)을 더합니다.

**증거** · [cron 기록](b4-1-cron.md)의 "알려진 감시 공백", [config/etc-logrotate.d-agent-app](../config/etc-logrotate.d-agent-app)

## 질문을 받기 전에 먼저 말해 둘 한계

- 로그 순환은 하루 한 번 검사하므로 엄격한 실시간 10MB 상한이 아닙니다([1-8](#q1-8)).
- cron 실행은 화면 출력을 버리므로 자동 실행 중의 WARNING은 기록되지 않습니다([3-3](#q3-3)).
- 점검 대상의 소켓을 root가 소유하면 현재 로직은 PORT를 `PENDING`으로 판정합니다([4-1](#q4-1)).
- logrotate 대상은 `monitor.log` 하나이고 `agent_app.log`는 포함하지 않습니다([4-3](#q4-3)).

[story]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story?scene=1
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
