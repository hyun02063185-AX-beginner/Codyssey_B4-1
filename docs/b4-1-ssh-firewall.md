# B4-1 SSH·방화벽 설정 증거와 위협 모델

SSH는 TCP 20022에서만 대기하고 root 원격 로그인은 `PermitRootLogin no`로 차단돼 있습니다. UFW는 들어오는 연결을 기본 차단하고 TCP 20022·15034만 허용합니다. 이 문서는 그 실행 증거와, 두 설정이 왜 기본 보안인지를 위협 모델로 정리합니다.

- 실습 환경: OrbStack Linux Machine `b4-lab` (Ubuntu 24.04.5 LTS)
- 설정 원본: [config/sshd-b4-mission.conf](../config/sshd-b4-mission.conf) → `/etc/ssh/sshd_config.d/10-b4-mission.conf`
- 명령의 `B`는 `orb -m b4-lab sudo …`입니다([시연 안내서 STEP 0](peer-review.md#step-0-linux-서버-준비)).

## 1. SSH 포트 20022와 Root 원격 로그인 차단

### 1.1 실행 증거 (2026-12-19 20:05 KST, `b4-lab`)

포트 리슨 상태는 `ss -tulnp`로 확인합니다. sshd(pid 3867)가 IPv4·IPv6 모두 20022에서만 LISTEN 중이며, 22번에서 대기하는 sshd는 없습니다.

```text
$ B ss -tulnp | grep -E 'sshd|:20022'
tcp   LISTEN 0      128                0.0.0.0:20022      0.0.0.0:*    users:(("sshd",pid=3867,fd=3))
tcp   LISTEN 0      128                   [::]:20022         [::]:*    users:(("sshd",pid=3867,fd=4))
```

sshd가 실제로 적용한 최종 설정은 `sshd -T`로 확인합니다.

```text
$ B sshd -T | grep -E '^(port|permitrootlogin) '
port 20022
permitrootlogin no
```

### 1.2 Root 차단이 설정에 의한 것임을 확인한 시험

`ssh root@…`가 실패하는 것만으로는 "키가 없어서 실패"와 "root라서 차단"을 구분할 수 없습니다. 그래서 같은 공개키를 root에 임시로 등록하고 비교했습니다(2026-11-14, [환경 문서 §10](orbstack-environment.md#10-ssh-20022-구성-및-검증-기록)).

| 시험 | 결과 | 판정 |
|---|---|---|
| 일반 사용자로 같은 키 접속 | 로그인 성공 | 키 자체는 유효 |
| root에 같은 키를 임시 등록 후 접속 | `Permission denied`, sshd 로그 `ROOT LOGIN REFUSED FROM 192.168.139.3` | `PermitRootLogin no`에 의한 차단 |
| 임시 키 제거 확인 | `/root/.ssh/authorized_keys` 없음 | 원상 복구 |

sshd가 인증 실패가 아니라 `ROOT LOGIN REFUSED`를 기록했으므로, 유효한 키가 있어도 root 원격 로그인은 설정으로 거부됩니다. Mac에서 20022 TCP 연결과 OpenSSH 배너 응답도 확인했습니다([TCP 연결 시험 화면](evidence/screenshots/S1-S2-tcp-connect-2026-11-14.png), [배너 화면](evidence/screenshots/S1-ssh-banner-2026-11-14.png)).

참고: `b4-lab.orb.local:22`에 연결은 되지만 응답 주체는 Ubuntu sshd가 아니라 OrbStack 관리 SSH(배너 `SSH-2.0-OrbStack`)입니다. 위 `ss` 출력처럼 Machine 안의 sshd는 22번을 쓰지 않습니다.

## 2. 방화벽: UFW 기본 차단과 허용 포트

### 2.1 실행 증거 (2026-12-19 20:05 KST, `b4-lab`)

```text
$ B ufw status verbose
Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), deny (routed)
New profiles: skip

To                         Action      From
--                         ------      ----
20022/tcp                  ALLOW IN    Anywhere                   # SSH
15034/tcp                  ALLOW IN    Anywhere                   # Agent
20022/tcp (v6)             ALLOW IN    Anywhere (v6)              # SSH
15034/tcp (v6)             ALLOW IN    Anywhere (v6)              # Agent
```

### 2.2 정책과 확인 결과

| 항목 | 값 | 확인 |
|---|---|---|
| 상태 | `active`, 부팅 시 자동 시작(`ufw.service` enabled) | 위 출력 |
| 들어오는 연결 | 기본 차단 `deny (incoming)` | 위 출력 |
| 허용 포트 | TCP 20022(SSH), TCP 15034(Agent), 각각 IPv4·IPv6 | 위 출력 4줄 |
| Mac → Machine 연결 시험 | 20022 성공, 22·15035 timeout(UFW가 버림), 15034는 Agent 중지 시 refused·실행 시 성공 | [TCP 연결 시험 화면](evidence/screenshots/S1-S2-tcp-connect-2026-11-14.png), [수행 내역서 §2.2](b4-1-final-evidence.md#22-ufw--pass) |
| 적용 순서 | 원격 관리 중 스스로 접속을 끊지 않도록 20022 허용 규칙을 먼저 넣은 뒤 활성화 | 구성 기록 |

## 3. 위협 모델: 포트 변경과 Root 차단이 막는 것

두 설정은 막는 위협이 다릅니다. 포트 변경은 자동 공격의 양을 줄이고, root 차단은 뚫렸을 때의 피해를 줄입니다.

| 공격 시나리오 | 설정 | 효과 | 한계 |
|---|---|---|---|
| 인터넷 전체를 22번으로 훑는 자동 스캐너가 흔한 계정과 비밀번호를 대입(브루트포스) | 포트 22 → 20022 | 무차별 접속 시도와 인증 로그 소음이 크게 줄어, 진짜 이상 징후가 잘 보입니다 | 포트 스캔 한 번이면 20022도 찾습니다. 숨기는 효과(포트 난독화)일 뿐 근본 대책은 아닙니다 |
| 어느 Linux 서버에나 있는 계정 이름 `root`를 노린 대입 공격 | `PermitRootLogin no` | 공격자가 계정 이름까지 맞혀야 합니다. root로는 유효한 키가 있어도 들어올 수 없습니다 | 일반 계정의 인증이 약하면 여전히 위험합니다 |
| 원격 접속 성공 후 즉시 서버 전체 장악 | `PermitRootLogin no` + 최소 권한 계정 | 일반 계정 권한에서 멈추고, 관리 작업은 sudo를 거치므로 누가 무엇을 했는지 기록이 남습니다 | sudo 권한이 넓으면 효과가 줄어듭니다. 이 환경은 `agent-*` 계정에 sudo가 없고, 예외는 agent-admin의 `ufw status` 한 명령입니다 |
| SSH·Agent 외의 포트로 들어오는 접근 | UFW 기본 차단 | 허용하지 않은 포트는 연결 자체가 버려집니다 | 허용한 포트(20022·15034)의 프로그램 취약점은 막지 못합니다 |

그래서 이 설정들은 출발점이고 여러 겹으로 함께 써야 합니다(방화벽 → SSH 포트·root 차단 → 최소 권한 계정). 다음 단계로는 키 인증만 허용(`PasswordAuthentication no`), 대입 시도 자동 차단(fail2ban), 접속 가능 계정 제한(`AllowUsers`)이 있습니다. 이번 미션 범위에서는 적용하지 않았습니다. `agent-*` 계정은 비밀번호가 잠겨 있고 SSH 키가 없어 원격 로그인 대상으로 구성하지 않았습니다.

## 관련 문서

- [요구사항 수행 내역서 §2.1·§2.2](b4-1-final-evidence.md#21-ssh-포트-20022--root-로그인-차단--pass)
- [동료평가 확인 항목 답변 1-1·1-2·3-1](peer-review-checklist.md#q1-1)
- [OrbStack·SSH·UFW 구성 기록](orbstack-environment.md)
