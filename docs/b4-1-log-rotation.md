# B4-1 monitor.log 순환 (작업 12)

> **최종 정책(현재 적용값):** 요구는 "로그 최대 10MB, 최대 10개"입니다. 구현은 logrotate(`/etc/logrotate.d/agent-app`, 원본 [config/etc-logrotate.d-agent-app](../config/etc-logrotate.d-agent-app))로 **`size 9M`(9 MiB = 9,437,184 B 이상이면 순환) · `rotate 9`(활성 1개 + 보관본 `.1`~`.9` = 최대 10개)**입니다. 검사는 `logrotate.timer`가 하루 한 번 합니다. 10MB보다 낮은 9 MiB를 고른 이유는 검사 사이에 늘어나는 양(하루 약 90~105 KB)을 더해도 순환 직전 크기가 약 9.54 MB로 10,000,000 B와 10 MiB 모두보다 작기 때문입니다. 이 문서 본문의 `size 10M`(§2·작업 20의 표)은 작업 12·20 당시 값이고, 9M으로 바꾼 결정은 [작업 21](#작업-21-size-9m로-변경-최종-제출-기준)에 있습니다. 로그가 급증할 때의 운영 대응은 [§8](#8-로그-급증-시-운영-대응)에 있습니다.

> **현재 상태(2026-11-18 기준):** 정책은 작업 21에서 **`size 9M`(=9 MiB=9,437,184 B)·`rotate 9`(활성+순환본 9=최대 10개)** 로 변경됐습니다(관찰된 하루 증가량 기준으로 순환 직전 약 9.54 MB로 추정. 검사 사이에 임계값을 넘을 수 있음). 2026-11-13 당시 **설정 설치 후 `logrotate.timer` 실행 기록은 PENDING**이었으며, **2026-11-14 00:00:01 KST 실행·성공으로 해소**됐습니다(11-17·11-18 실행은 [S10-B 화면](evidence/screenshots/S10-B-logrotate-verification-2026-11-18.png)). 본환경 로그는 9 MiB 미만이라 실제 순환은 일어나지 않았고 이것이 정상입니다([수행 내역서 §2.10](b4-1-final-evidence.md#210-로그-순환-최대-10mb--10개--pass)). 본문 §3~§5의 "PENDING"은 당시 기록입니다. 본문의 `size 10M`/10 MiB 수치는 작업 12·20 당시 기록입니다. 아래 본문의 "fd 9 유지", "`agent-dev`·`agent-test` 차단", "실행당 10줄" 서술은 당시 기록이며 [작업 20](#작업-20-운영-검증과-공식-요구사항-정합성)이 우선합니다.


- 일시: 2026-11-13 / 기준 커밋 `7ebb50f`
- 범위: `monitor.log` 순환 설정·검증·적용. `agent-admin` 매분 cron 등록, Agent, bootstrap, SSH·UFW·사용자·그룹 변경은 하지 않음. `monitor.sh`는 수정하지 않음(이번 작업의 코드 변경 없음).
- 값의 구분: **[승인된 실습 설계]** 크기·보존 수·소유자(공식 원문 미확인) / **[적용됨]** Ubuntu 반영 / **[실측]** 테스트 결과.

## 1. 선택한 방식: logrotate, rename + create

| 비교 | rename + create (**채택**) | copytruncate (미채택) |
|---|---|---|
| 동작 | 활성 파일을 `.1`로 rename → 새 활성 파일 생성 | 활성 파일을 `.1`로 복사 → 원본을 truncate |
| `monitor.sh`(fd 9)와의 관계 | `monitor.sh`는 **실행마다** `monitor.log`를 append로 열고 한 번 실행(약 2초) 동안 fd 9를 유지. rename 이후에도 실행 중인 인스턴스는 같은 inode(= `.1`)에 계속 기록하므로 **한 번의 실행이 통째로 `.1`에** 남고, 다음 실행부터 새 활성 파일 사용. 순환 신호(`postrotate`)·재오픈 불필요 | 복사~truncate 사이에 쓰인 줄이 유실될 수 있고(재현이 어려운 이론적 구간), 실행 중이던 인스턴스의 출력이 **두 파일로 분할**됨 |
| [실측] | 실행 중 순환: 10줄 전체가 `.1`, 새 활성 로그 0바이트, 손실·분할 없음 | 같은 시나리오: 6줄은 `.1`, 4줄은 활성 로그로 **분할** |

선택 근거: 로그 쓰기 프로세스가 짧게 살고 매번 파일을 다시 열기 때문에 rename 방식의 약점(프로세스가 옛 fd를 오래 쥐는 문제)이 없습니다. 열려 있던 fd가 `.1`을 가리킨 채 남아 있는 것은 순환 전에 시작된 실행 하나가 끝날 때까지이며 무해합니다.

**미검증 위험(이론):** logrotate가 rename한 직후~새 파일을 `create`하기 직전에 `monitor.sh`가 시작되면 그 파일을 스크립트가 먼저 만들 수 있고(소유 `agent-admin`, 그룹 상속, mode 660 — 호환되는 파일) logrotate는 "파일 존재"로 해당 회차의 `create`가 오류가 날 수 있습니다. 로그 데이터는 잃지 않지만 실제로 재현·검증하지는 않았습니다.

## 2. 설정 파일 (작업 12 당시 · 현재는 `size 9M`)

> 아래 설정과 표의 `size 10M`은 작업 12 당시 값입니다. 현재 적용값은 맨 위 "최종 정책"과 [config/etc-logrotate.d-agent-app](../config/etc-logrotate.d-agent-app)입니다. 나머지 옵션(`su`, `rotate 9`, `create`, `missingok`, `notifempty`, `nocompress`)은 그대로입니다.

- 저장소: [config/etc-logrotate.d-agent-app](../config/etc-logrotate.d-agent-app) → Ubuntu: `/etc/logrotate.d/agent-app` (`root:root`, `0644`, 작업 전 없었음)

```
/var/log/agent-app/monitor.log {
    su agent-admin agent-core
    size 10M
    rotate 9
    create 0660 agent-admin agent-core
    missingok
    notifempty
    nocompress
}
```

| 옵션 | 의미·이유 |
|---|---|
| `size 10M` | 활성 로그가 **10 MiB(10485760 B) 이상**이면 순환. [실측] 10485759 B는 순환 안 함, 10485760 B부터 순환(logrotate 3.21은 `>=`). 작업 지시의 "초과"가 아닌 "이상"임에 주의. 시간 기준(daily 등)은 쓰지 않음 |
| `rotate 9` | 순환본 최대 9개 → 활성 1 + `monitor.log.1`~`.9` = **최대 10개 파일**. 가장 오래된 `.9`는 다음 순환 때 삭제 |
| `create 0660 agent-admin agent-core` | 새 활성 파일의 mode·소유자·그룹. 기존 활성 로그와 동일 |
| `su agent-admin agent-core` | 로그 디렉터리(`root:agent-core 2770`)가 root가 아닌 그룹에 쓰기 가능해서 `su` 없이는 logrotate가 거부함([실측] `parent directory has insecure permissions`로 순환 거부). `su`를 지정하면 순환이 `agent-admin:agent-core` 권한으로 수행됨([실측] 디버그 출력 `switching euid from 0 to 1000 and egid from 0 to 1001`) |
| `missingok`, `notifempty` | 파일이 없거나 비어 있으면 건너뜀 |
| `nocompress` | 압축하지 않음(최대 약 100 MiB). 압축·`dateext`는 필요 시 추가(공식 요구 없음) |

## 3. 검증 결과 [실측]

방법: 실제 로그는 건드리지 않고 `/tmp`의 독립 디렉터리에서 **실제 로그 디렉터리와 같은 권한**(`root:agent-core 2770` + `g:agent-core:rwx`/mask/other `---` access·default ACL)과 **같은 옵션**(경로만 치환한 설정)으로 `logrotate -s <임시 state>`를 실행. 대용량 데이터는 sparse 파일(`truncate`)과 마커 줄(`GEN-NN`)로 만들었고, 실제 텍스트 데이터 보존은 12.5 MB 텍스트로 별도 검증. 테스트 후 임시 디렉터리 삭제, **실제 `monitor.log`의 inode·sha256은 테스트 전후 동일**. 총 **37건 PASS / 0 FAIL**.

| # | 항목 | 결과 | 판정 |
|---|---|---|---|
| 1 | 설정 구문(`logrotate -d`) | error 없음, `10485760 bytes (9 rotations)` | PASS |
| 2 | 10 MiB 미만(10485759 B, 1000 B) | 순환 안 함, 소유·mode 불변 | PASS |
| 3 | 정확히 10485760 B | 순환됨(`>=`) | PASS |
| 4 | 초과(10485761 B) | `.1` 생성, 새 활성 로그 크기 0, `0660 agent-admin:agent-core` | PASS |
| 5 | 순환 전후 데이터 | `.1`의 inode·sha256이 순환 전 활성 로그와 동일(sparse), 12.5 MB 텍스트도 sha256 동일 | PASS |
| 6 | 순환본·새 로그 권한 | 모두 `660 agent-admin:agent-core`, 새 파일은 디렉터리 default ACL로 `group:agent-core:rwx`(실효 `rw-`), mask `rw-`, `other::---` | PASS |
| 7 | 순환 후 기록 | `monitor.sh`(`agent-admin`)가 새 활성 로그에 10줄 기록, 직접 append도 가능 | PASS |
| 8 | 접근 차단 유지 | `agent-dev`·`agent-test`: 활성 로그·순환본 읽기, 쓰기, 디렉터리 목록 모두 거부(순환본 존재 확인 후) | PASS |
| 9 | 반복 순환 12회 | 최대 보존 파일 10개, 최종 `monitor.log` + `.1`~`.9`(`.10` 없음), `.1`=최신(GEN-12), `.9`=GEN-04, 가장 오래된 GEN-01~03만 정책에 따라 삭제 | PASS |
| 10 | `monitor.sh` 실행 중 순환 | 실행 정상 종료(exit 1), 10줄 전체가 `.1`, 새 활성 로그에는 없음, 다음 실행은 새 로그에 기록 | PASS |
| 11 | 대조: copytruncate | 한 번의 실행이 `.1`(6줄)과 활성 로그(4줄)로 분할 | 참고 |
| 12 | 대조: `su` 제거 | `insecure permissions`로 순환 거부 → `su` 필요 | 참고 |

**하네스 오류와 정정:** 첫 실행에서 9건이 실패했습니다. 대부분은 root가 아닌 셸에서 `sudo wc -l < 파일`·`$D/*` 글롭을 써서 읽기가 막힌 하네스 오류(스크립트·설정과 무관)였지만, **하나는 실제 사실 오류**였습니다. 저는 "10 MiB 초과(`>`)에서 순환"이라고 설정 주석에 적었으나 logrotate 3.21은 **`>=`** 입니다. 주석과 문서를 정정했고 경계 테스트를 10485759 B(미순환)/10485760 B(순환)로 바꿔 재실행했습니다.

## 4. 실제 적용 [적용됨]

| 항목 | 결과 |
|---|---|
| 설정 파일 | `/etc/logrotate.d/agent-app` `root:root 0644`, 저장소 파일과 동일(`cmp`) |
| 구문·해석 | `logrotate -d`: 오류 없음. 전역 설정(`/etc/logrotate.conf`, `include /etc/logrotate.d`) 디버그 실행에서도 이 로그가 대상에 포함되고 오류 0건 |
| 실제 로그 | **강제 순환·초기화·대용량 추가 없음.** 비강제 실행(`logrotate -v /etc/logrotate.d/agent-app`): `log does not need rotating`, 실제 `monitor.log`의 inode·sha256 불변 |
| 순환 후 기록 | 적용 후 `agent-admin`으로 `monitor.sh` 1회 실행 → 실제 로그에 10줄 추가(터미널과 동일), `660 agent-admin:agent-core` 유지, `agent-dev`·`agent-test` 거부 |
| state | `/var/lib/logrotate/status`에 `monitor.log` 항목 생성(비강제 실행의 부수 효과) |

실제 로그에는 지금까지의 검증 실행 5회분(50줄)이 있습니다. 삭제·초기화하지 않았습니다.

### 자동 순환이 동작하는 범위 / 아직 아닌 범위

| 구분 | 내용 |
|---|---|
| 실행 주체·주기 | systemd `logrotate.timer`(`OnCalendar=daily`, `AccuracySec=1h`, `Persistent=true`, 활성·enabled) → `logrotate.service` → `logrotate /etc/logrotate.conf`(root) → 이 설정은 `su`로 `agent-admin:agent-core` 권한으로 수행. 다음 실행 예정 2026-11-14 00:00 KST (최대 약 1시간 지연). `/etc/cron.daily/logrotate`는 systemd가 있으면 즉시 종료(중복 실행 없음) |
| **동작함(실측)** | 설정 구문, 전역 설정에 포함, 크기 판정, 순환·권한·보존 수, `su` 하에서의 순환(임시 환경) |
| **미검증(PENDING)** | **실제 타이머가 발동해 이 설정이 실행되는 것**(`logrotate.timer`가 다음에 실행될 때 확인 필요. 이번에는 `logrotate.service`를 수동 시작하지 않았음: 전역 설정이 다른 시스템 로그도 순환시키기 때문), 실제 로그 디렉터리에서의 실제 순환(10 MiB에 도달한 적 없음) |
| **엄격한 최대 크기 아님** | 크기는 **logrotate가 실행될 때만** 검사됩니다. 일 1회이므로 그 사이 10 MiB를 넘을 수 있습니다. 매분 실행 시 로그 증가량은 약 1.1 KB/회 × 1440회 ≈ 1.6 MB/일(**추정**, cron 미등록 상태라 실측 아님)이라 하루 검사 간격의 초과분은 대략 이 정도이며, 10 MiB 도달에는 약 6일, 10개 보존은 약 2개월치로 추산됩니다. 더 촘촘한 검사(예: cron에서 주기적으로 `logrotate`)는 cron 작업에서 결정 |
| 이번 범위 밖 | `agent-admin` 매분 cron 등록 및 cron 환경에서의 최종 검증 |

## 5. 보안·권한 요약

- 설정 파일은 root 소유 0644(logrotate는 비root 소유·쓰기 가능 설정 파일을 거부). 비밀정보 없음.
- 순환은 root가 아니라 `agent-admin:agent-core` 권한으로 수행되어, 그룹 쓰기 가능 디렉터리에서 root 권한으로 파일 작업을 하는 위험을 피함(logrotate의 insecure parent 검사가 요구하는 구성).
- 비허용 계정(`agent-dev`, `agent-test`)의 접근 차단은 순환 후에도 유지(§3-8).
- `agent-admin`은 sudo 권한이 없으며 이번 작업에서도 추가하지 않음.

## 6. Mac 초기화 후 재현

전제: 사용자·그룹·권한(권한 설계 11장), `monitor.sh` 및 로그 파일(monitor 기록 §2.1·§6)이 구성되어 있음.

```bash
# 설정 설치 (없을 때만; 덮어쓰지 않음)
orb -m b4-lab sudo test ! -e /etc/logrotate.d/agent-app && \
orb -m b4-lab sudo install -o root -g root -m 0644 /dev/stdin /etc/logrotate.d/agent-app < config/etc-logrotate.d-agent-app

# 검증 (변경 없음)
orb -m b4-lab sudo cat /etc/logrotate.d/agent-app | cmp - config/etc-logrotate.d-agent-app && echo IDENTICAL
orb -m b4-lab sudo logrotate -d /etc/logrotate.d/agent-app          # 디버그: 오류 없어야 함
orb -m b4-lab sudo logrotate -v /etc/logrotate.d/agent-app          # 비강제: 10 MiB 미만이면 "does not need rotating"
orb -m b4-lab systemctl is-active logrotate.timer
```

(위 명령은 Mac 터미널에서 실행합니다. Machine 내부 셸에서 직접 실행한다면 `orb -m b4-lab` 접두사를 빼고 저장소 파일 경로를 맞춥니다.)

## 7. 남은 문제·다음 작업 주의

1. (cron 등록·소속 반영은 작업 13에서 확인됨.) **실제 타이머 발동 시 이 설정이 실행되는지**(다음 `logrotate.timer` 실행 후 `/var/lib/logrotate/status`와 `journalctl -u logrotate`) 확인.
2. 더 촘촘한 크기 검사가 필요한지 결정(일 1회 검사의 초과 허용 여부, 공식 원문의 "최대 10MB" 해석).
3. 크기·보존 수·소유자·압축 여부를 공식 원문과 대조(현재 [승인된 실습 설계]).
4. rename 직후 `create` 사이 경합(§1)은 미검증.
5. 순환본 `mv` 시 mode 승계와 `create` 옵션은 확인됨. Agent 확보 후 Agent 로그가 같은 디렉터리에 생기면 별도 순환 설정이 필요할 수 있음.

---

## 작업 20: 운영 검증과 공식 요구사항 정합성

기준 SHA `8944e70`. 정책 값은 변경하지 않고(주석만 보강) 유지했습니다.

### 1. 정책 검토

> 이 표의 `size 10M`은 작업 20 당시 값입니다. 이 검토 결과에 따라 [작업 21](#작업-21-size-9m로-변경-최종-제출-기준)에서 `size 9M`으로 바꿨습니다.

| 항목 | 값 | 판정 |
|---|---|---|
| `size 10M` | logrotate의 `M` = 1024², 즉 **10 MiB = 10,485,760 B** (실측: 10,485,759 B는 미순환, 10,485,760 B 이상 순환, `>=`) | 공식 "10MB"를 MiB로 해석하면 충족. 십진 10 MB(10,000,000 B)로 해석하면 4.9% 큼 → 설정 주석에 `size 9M` 대안 명시 |
| `rotate 9` | 활성 1 + `.1`~`.9` = **최대 10개** (실측 13회 순환 후 정확히 10개, `.10` 없음) | 충족 |
| `create 0660 agent-admin agent-core` | 새 활성 로그 `660 agent-admin:agent-core` | 충족(순환본·새 파일 모두 실측) |
| 순환 방식 | **크기 임계 도달 후 주기적(일 1회) 순환**. 엄격한 최대 크기 보장 **아님** | 아래 |

**엄격 제한 여부:** `logrotate.timer`가 `OnCalendar=daily`(`AccuracySec=1h`)로 하루 한 번 크기를 검사하므로, 활성 로그는 검사 사이에 임계값을 넘을 수 있습니다. 현재 공식 형식은 실행당 한 줄(63~73 B) × 1440회/일 = **약 90~105 KB/일**이므로 순환 직전 파일은 최대 `10 MiB + 약 0.1 MB`입니다. 최초 순환까지 약 100~115일(활성 로그가 비어 있을 때), 디스크 사용 상한은 10파일 × 약 10.1 MiB ≈ 105 MB(`nocompress`). 더 엄격한 한도가 필요하면 `size`를 낮추거나(`9M`) 타이머를 더 자주 돌려야 하는데, 공식 요구가 임계값 도달 시 순환·10개 보존이므로 이번에는 복잡도를 늘리지 않았습니다. 같은 디렉터리의 `agent_app.log`(Agent 자체 로그)는 이 설정의 대상이 아닙니다(후속 검토 항목).

### 2. 격리 환경 시험 (`b4-recovery-test`, 임시 디렉터리: 실제 로그 디렉터리와 같은 `root:agent-core 2770`+ACL, 실제 `/etc/logrotate.d/agent-app`의 옵션 그대로)

| 항목 | 결과 |
|---|---|
| 임계값 | 1000 B, 10,485,759 B → 순환 안 함 / 10,485,760 B(동일), 10,485,761 B(초과) → 순환 |
| 연속 순환 13회 | 세대마다 실제 `monitor.sh` 공식 기록 1줄 + 공식 형식 채움 줄로 10 MiB 생성 → 매번 `.1`의 sha256이 순환 직전 활성 파일과 **동일**. 최종 파일 10개(활성 0 B + `.1`~`.9`), 보존된 가장 오래된 세대 = 5번째(1~4번째만 삭제), `.10` 없음 |
| 소유·권한 | 활성·순환본 전부 `agent-admin:agent-core 660` |
| 데이터 | 순환본 첫 줄이 공식 형식 기록(실제 `monitor.sh` 출력) |

### 3. 실제 systemd `logrotate.service` 시험 (`b4-recovery-test`, 실제 설정·실제 `monitor.log`, cron 동작 중)

실제 로그에 공식 형식 줄을 덧붙여 10 MiB로 만든 뒤 `systemctl start logrotate.service`(타이머가 하는 것과 같은 서비스)를 6회 실행했습니다(테스트 Machine에서만 수행, 시험 부산물은 정리).

| 항목 | 결과 |
|---|---|
| 서비스 결과 | 6회 모두 `Result=success`, `.1`=순환 직전 파일(sha256 동일), 새 활성 로그 0 B, `/var/lib/logrotate/status` 갱신 |
| 순환 후 cron | 다음 분의 cron 기록이 새 `monitor.log`에 공식 형식 1줄로 추가, `660 agent-admin:agent-core`, default ACL(`group:agent-core:rwx`) 유지 |
| **순환 중 데이터 손실** | `monitor.sh` 30회를 연속 실행하는 동안 서비스 순환 3회 → 실제 기록 전 `28`, 후 `58` → **증가분 정확히 30(손실·중복 0)**. 순환 직전 쓰인 기록은 `.1`에 그대로 남음 |
| 접근 | `agent-test` 순환본 읽기 거부. `agent-dev`는 읽기 가능 — 작업 16부터 `agent-core` 소속이라 공식 권한표(`agent-dev` 로그 R/W)와 일치(이 문서 §3-8의 "agent-dev 거부"는 작업 12 당시 소속 기준) |

`monitor.sh`는 실행 끝에서 열기→한 번 write→닫기(작업 18)라 이전의 "fd 9를 한 실행 동안 유지" 논거(§1)는 더 강해졌고, rename 직후~`create` 직전 경합(§7-4)도 위 동시 시험에서 발생하지 않았습니다(로그가 없어도 `monitor.sh`가 `agent-admin:agent-core`·umask 007로 생성하며 default ACL이 적용됨).

### 4. 운영 타이머 상태 (본환경 `b4-lab`, 2026-11-13 21:09 KST)

| 항목 | 값 |
|---|---|
| `logrotate.timer` | active, enabled, `OnCalendar=daily`, 다음 실행 **2026-11-14 00:00 KST**(`AccuracySec=1h` → 00:00~01:00) |
| 마지막 실행 | 2026-11-13 00:00:40 — **설정 설치(2026-11-13 16시대) 이전** |
| `logrotate.service` 로그 | 11-12·11-13 00:00:40 두 번 `Finished`. 설정 설치 후 실행 기록 **없음** |
| `/var/lib/logrotate/status` | `monitor.log 2026-11-13-16:0:0`(설치 시 수동 비강제 실행의 부수 효과, 타이머 아님) |
| 현재 `monitor.log` | 약 270 KB(10 MiB의 2.6%) |

**판정(구분):**
1. 서비스·설정이 순환을 올바르게 수행함 — **PASS**(위 §2·§3, 테스트 Machine, 실제 `logrotate.service` 사용).
2. 타이머 자체가 예약돼 동작함 — 설정 설치 이전 두 번의 실행 기록과 다음 예약 시각 확인 = **PASS(예약)**.
3. **설정 설치 후 타이머가 이 설정을 실행한 기록 — PENDING**(첫 기회는 2026-11-14 00:00~01:00).
4. **본환경 `monitor.log`가 실제로 순환됨 — PENDING**, 그리고 타이머가 실행돼도 로그가 10 MiB 미만이라 `log does not need rotating`이 정상입니다. 즉 타이머 실행 사실과 순환 사실은 별개이며, 본환경 실제 순환은 약 100일 이상 뒤에야 일어납니다.

확인 명령(2026-11-14 01:00 이후, 읽기 전용):
```bash
orb -m b4-lab sudo journalctl -u logrotate.service --since '2026-11-14 00:00' --no-pager
orb -m b4-lab sudo grep agent-app /var/lib/logrotate/status     # 날짜가 2026-11-14-…로 바뀌면 타이머가 이 설정을 평가한 것
```

---

## 작업 21: `size 9M`로 변경 (최종 제출 기준)

**결정:** 십진 10 MB(10,000,000 B)로 읽어도 10 MiB로 읽어도 위반하지 않도록 임계값을 **9 MiB = 9,437,184 B**로 낮췄습니다. 근거: 일 1회 검사 사이 증가량이 약 90~105 KB/일이므로 순환 직전 파일은 최대 약 9,437,184 + 105,000 ≈ **9.54 MB** — 두 해석 모두 10 MB 미만. `size 10M`(10,485,760 B)은 십진 해석에서 초과합니다. `rotate 9`(활성+순환본 9=최대 10개), `create 0660 agent-admin agent-core`, `su agent-admin agent-core`는 그대로입니다.

**한계(변함없음):** 이것은 "임계값 도달 후 주기적 순환"이지 절대 최대 크기 보장이 아닙니다. 타이머가 일 1회만 크기를 검사하고(`AccuracySec=1h`), logrotate가 며칠 실행되지 않으면 파일은 더 커질 수 있습니다. 과제 목적을 넘는 구현(시간 단위 타이머, `maxsize` 감시 등)은 추가하지 않았습니다. 디스크 상한 ≈ 10파일 × 9.54 MB ≈ 96 MB(`nocompress`).

**검증 (`b4-recovery-test`, 실제 `/etc/logrotate.d/agent-app` 옵션):**

| 항목 | 결과 |
|---|---|
| 유효 임계값 | `logrotate -d`: `9437184 bytes (9 rotations)` |
| 경계 | 1000 B·9,437,183 B → 순환 안 함 / 9,437,184 B(동일)·9,437,185 B·10,000,000 B → 순환 |
| 연속 순환 14회 | 매번 `.1` sha256 = 순환 직전 파일. 파일 10개(활성 0 B + `.1`~`.9`), `.10` 없음, 가장 오래된 보존 세대는 6번째(1~5번째 삭제), 전부 `agent-admin:agent-core 660`, 순환본 첫 줄은 실제 `monitor.sh`의 공식 형식 기록 |
| 실제 `logrotate.service` | 실제 로그 9 MiB → `Result=success`, `.1` sha256 동일, 새 `monitor.log` 0 B → 다음 cron 기록이 공식 형식으로 추가, `660 agent-admin:agent-core` |

**`b4-lab` 적용:** `bootstrap apply --allow-existing`으로 설정 파일 1개만 교체(`CHG logrotate`), 2회차 `changed=0`. 기존 `monitor.log`(2,319줄)는 순환·초기화하지 않았고 소유권·cron·`monitor.sh`는 그대로입니다. 타이머 상태는 §4와 같습니다(설치 후 실행 기록 없음 → PENDING, 다음 예약 2026-11-14 00:00 KST).

## 8. 로그 급증 시 운영 대응

로그가 급증해 디스크가 가득 찰 위험이 있으면 운영자는 **단기: 확인 → 삭제 → 회전(순환)**, **중기: 원인 수정·정책 강화 → 감시** 순서로 대응합니다. 단기에는 디스크를 지키고, 중기에는 다시 생기지 않게 합니다.

### 8.1 단기: 지금 디스크가 차고 있을 때

1. 원인 확인: `df -h /`로 남은 공간을, `du -sh /var/log/* | sort -h`와 `ls -lS /var/log/agent-app`으로 커진 파일을 찾습니다.
2. 증거 보존: 비우기 전에 급증 구간을 따로 복사하거나 압축해 원인 분석용으로 남깁니다.
3. 삭제: 이미 순환된 오래된 보관본(`monitor.log.9`, `.8` …)부터 지웁니다. 보관본은 어떤 프로그램도 열어 두지 않으므로 지우는 즉시 공간이 돌아옵니다.
4. 회전(순환): 활성 로그가 크면 `sudo logrotate -f /etc/logrotate.d/agent-app`로 강제 순환합니다. 현재 파일을 `.1`로 넘기고 새 빈 파일을 만듭니다. 보관이 필요 없는 활성 로그는 `truncate -s 0 <파일>`로 비웁니다.
5. 주의: 프로그램이 열어 둔 활성 로그를 `rm`으로 지우면 프로그램이 파일을 계속 잡고 있어 공간이 돌아오지 않습니다(`lsof +L1`로 확인). `monitor.sh`는 한 줄을 쓸 때만 파일을 열지만, Agent처럼 로그를 계속 열어 두는 프로그램은 다릅니다.
6. 결과 확인: 다시 `df -h /`로 공간이 돌아왔는지 보고, 다음 cron 실행에서 `monitor.log`에 새 줄이 기록되는지 확인합니다.

### 8.2 중기: 다시 생기지 않게

- 원인 수정: 로그를 과하게 쓰는 프로세스, 너무 상세한 로그 수준, 반복되는 오류를 고칩니다. `monitor.log`는 실행당 고정 길이 한 줄이라 스스로 급증하지 않으므로, 커졌다면 crontab 중복 등록, cron 출력을 로그로 돌린 설정 변경, 반복 수동 실행을 먼저 의심합니다.
- 정책 강화: 순환 검사를 하루 한 번에서 매시간으로 바꾸고 `maxsize`로 크기 상한을 걸며, 보관본은 `compress`로 압축합니다.
- 대상 확대: 지금 설정은 `monitor.log`만 다룹니다. 같은 폴더의 `agent_app.log`(제공 Agent 자체 로그)는 몇 초마다 기록되므로 순환 대상에 넣어야 합니다. 실제 운영에서 급증할 가능성은 이쪽이 더 큽니다.

### 8.3 감시: 일찍 알아채기

- 이미 있는 것: `monitor.sh`의 `DISK_USED > 80%` WARNING.
- 추가할 것: 로그 파일 크기·증가 속도 경고(예: 1시간에 1MB 이상), 마지막 기록 시각 점검(로그가 멈춰도 알 수 있게), WARNING을 `logger`로 syslog에 남기기. cron 실행은 화면 출력을 버리므로 지금은 자동 실행 중의 WARNING이 기록되지 않습니다.
