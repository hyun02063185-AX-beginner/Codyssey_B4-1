# B4-1 동료평가 명령어 학습 안내서

[동료평가 시연 안내서](peer-review.md)의 STEP 0~11에서 실행하는 명령어를 하나씩 풀어 설명합니다. Linux 명령어를 처음 접하는 학습자가 **명령이 무엇을 하는지, 옵션이 어떤 뜻인지, 결과를 어떻게 읽는지** 이해하고 동료에게 직접 설명할 수 있도록 하는 것이 목표입니다.

- 실습은 [시연 안내서](peer-review.md)에서 진행하고, 이 문서는 설명이 필요할 때 펼쳐 봅니다. 각 STEP 끝의 링크로 실습 위치로 돌아갈 수 있습니다.
- 개념 자체(SSH란 무엇인가, 방화벽이 왜 필요한가 등)는 각 STEP의 [미션 스토리][story] 장면에서 다룹니다. 이 문서는 명령어 사용법에 집중합니다.
- 한 번 설명한 명령과 기호는 이후 STEP에서 링크로 대신합니다.

**목차** — [읽는 방법](#읽는-방법) · [STEP 0](#step-0-linux-서버-준비) · [STEP 1](#step-1-ssh-원격-접속) · [STEP 2](#step-2-방화벽) · [STEP 3](#step-3-사용자와-그룹) · [STEP 4](#step-4-디렉터리-접근-권한) · [STEP 5](#step-5-환경변수) · [STEP 6](#step-6-agent-실행) · [STEP 7](#step-7-모니터링-스크립트) · [STEP 8](#step-8-장애와-경고-판정) · [STEP 9](#step-9-로그-기록) · [STEP 10](#step-10-cron) · [STEP 11](#step-11-logrotate) · [전체 정리](#전체-정리)

## 읽는 방법

### 명령어 · 옵션 · 인자

명령 한 줄은 보통 세 부분으로 나뉩니다.

```text
ls   -l   /opt/agent-app
│    │    └─ 인자(argument): 명령이 다룰 대상
│    └────── 옵션(option): 명령의 동작 방식을 바꾸는 스위치, 보통 - 또는 --로 시작
└─────────── 명령어(command): 실행할 프로그램 이름
```

옵션 중에는 값을 함께 받는 것이 있습니다. 예를 들어 `useradd -s /bin/bash`에서 `/bin/bash`는 `-s` 옵션의 값입니다. 이 문서의 표는 **구분** 열에 명령어·옵션·인자를 나눠 표시합니다.

### 각 STEP의 구성

| 항목 | 내용 |
|---|---|
| ① 목적 | 이 명령으로 무엇을 확인하는가 |
| ② 실행 명령 | 시연 안내서와 똑같은 명령 |
| ③ 구성 요소 | 명령어·옵션·인자별 의미. 복합 명령은 처리 순서대로 |
| ④ 결과와 해석 | 예상 출력과 읽는 법. **결과 종류**를 함께 표시 |
| ⑤ 설명 포인트 | 동료평가에서 말로 설명할 핵심 |

**결과 종류**는 두 가지로 구분합니다.

- **설정 조회** — 설정 파일이나 시스템에 저장된 값을 읽어 보여 줍니다. "이렇게 동작하도록 정해져 있다"는 뜻이며, 실제로 그렇게 동작했다는 증명은 아닙니다.
- **실제 동작 확인** — 연결, 파일 접근, 프로세스 실행처럼 실제로 일어난 일을 보여 줍니다.

예상 출력에서 시각·PID·GID처럼 실행할 때마다 달라지는 값은 `(PID)`처럼 괄호로 표시하거나 예시 값으로 적었습니다.

### 어디에서 실행되는가: Mac과 Machine

시연 명령은 Mac 터미널에서 입력하지만, `B`로 시작하는 명령은 OrbStack Machine(`b4-lab`) 안에서 실행됩니다. 이 구분이 파이프(`|`)나 변수를 이해하는 데 중요합니다.

| 위치 | 실행되는 것 |
|---|---|
| Mac | `orb`, `nc`, `grep`(파이프 뒤쪽), `./scripts/demo-agent.sh`·`./scripts/demo-logrotate.sh`, 변수 대입과 `$변수` 치환 |
| Machine 안 | `B` 또는 `orb -m "$MACHINE"` 뒤에 붙은 명령 |

## STEP 0. Linux 서버 준비

> [실습 STEP 0으로 돌아가기](peer-review.md#step-0-linux-서버-준비) · [미션 스토리 1/13][scene1]

**① 목적** · 터미널에 `orb` 명령을 쓸 수 있게 하고, 이후 STEP에서 반복해 쓸 변수와 `B` 단축 함수를 만든 뒤 Machine이 실행 중인지 확인합니다.

**② 실행 명령**

```bash
export PATH="$HOME/.orbstack/bin:$PATH"
MACHINE=b4-lab
MONITOR_LOG=/var/log/agent-app/monitor.log
B() { orb -m "$MACHINE" sudo "$@" </dev/null; }

orb list
```

**③ 구성 요소**

*1줄 — `export PATH="$HOME/.orbstack/bin:$PATH"`*

| 요소 | 구분 | 의미 |
|---|---|---|
| `export` | 명령어(셸 내장) | 변수를 **환경변수**로 만들어, 이 셸에서 실행하는 프로그램에도 전달합니다 |
| `PATH` | 환경변수 | 명령 이름을 입력했을 때 실행 파일을 찾아볼 디렉터리 목록. `:`로 구분하며 앞에서부터 찾습니다 |
| `$HOME` | 환경변수 | 현재 사용자의 홈 디렉터리(예: `/Users/이름`) |
| `"$HOME/.orbstack/bin:$PATH"` | 값 | OrbStack 명령 폴더를 기존 목록 **맨 앞**에 붙인 새 목록 |

*2~3줄 — 변수 선언*

| 요소 | 의미 |
|---|---|
| `MACHINE=b4-lab` | 셸 변수 `MACHINE`에 Machine 이름을 저장합니다. `=` 양옆에 공백이 있으면 안 됩니다 |
| `MONITOR_LOG=…` | 운영 로그 파일 경로를 저장합니다. STEP 9~10에서 사용합니다 |

`export`를 붙이지 않은 변수는 현재 셸 안에서만 쓰입니다. `$MACHINE`처럼 `$`를 붙이면 셸이 명령을 실행하기 **전에** 저장된 값으로 바꿔 넣습니다(변수 치환).

*4줄 — `B() { orb -m "$MACHINE" sudo "$@" </dev/null; }`*

| 요소 | 구분 | 의미 |
|---|---|---|
| `B() { …; }` | 함수 정의 | `B`라는 이름의 짧은 명령을 만듭니다 |
| `orb` | 명령어 | OrbStack을 조작하는 Mac용 프로그램 |
| `-m "$MACHINE"` | 옵션 + 값 | 명령을 실행할 Machine 지정(`b4-lab`) |
| `sudo` | 명령어 | 뒤의 명령을 관리자(root) 권한으로 실행 |
| `"$@"` | 특수 변수 | `B` 뒤에 적은 **모든 인자**를 하나하나 그대로 전달. 따옴표 덕분에 공백이 들어간 인자도 쪼개지지 않습니다 |
| `</dev/null` | 입력 재지정 | 키보드 입력 대신 빈 입력을 연결. 붙여 넣은 다음 줄의 명령을 Machine 쪽 명령이 입력으로 가져가 버리는 일을 막습니다 |

따라서 `B getent group agent-core`는 셸 안에서 아래 명령으로 바뀌어 실행됩니다.

```text
orb -m b4-lab sudo getent group agent-core </dev/null
```

*6줄 — `orb list`* · OrbStack에 등록된 Machine 목록과 상태를 보여 줍니다.

**④ 결과와 해석** · 결과 종류: 실제 동작 확인

```text
NAME    STATE    DISTRO  VERSION  ARCH
b4-lab  running  ubuntu  noble    amd64
```

| 열 | 의미 |
|---|---|
| `STATE` | `running`이면 Machine이 켜져 있습니다. `stopped`이면 이후 명령이 실행되지 않습니다 |
| `DISTRO` / `VERSION` | Ubuntu, `noble`(= 24.04) |
| `ARCH` | CPU 구조. `amd64`(x86-64)용 제공 Agent를 실행할 수 있는 환경입니다 |

변수 선언과 함수 정의는 아무것도 출력하지 않는 것이 정상입니다.

> **구성 참고** · `orb create ubuntu:noble b4-lab` — `create`는 하위 명령, `ubuntu:noble`은 배포판:버전, `b4-lab`은 새 Machine 이름입니다.

**⑤ 설명 포인트**

- `B`는 "Machine 안에서 root로 실행"을 줄여 쓴 함수이며, `"$@"`로 뒤에 붙은 명령을 그대로 넘깁니다.
- 변수와 함수는 **터미널마다** 따로 존재하므로 터미널 1과 2에서 각각 실행합니다.

[↑ 실습 STEP 0](peer-review.md#step-0-linux-서버-준비)

## STEP 1. SSH 원격 접속

> [실습 STEP 1로 돌아가기](peer-review.md#step-1-ssh-원격-접속) · [미션 스토리 2/13][scene2]

**① 목적** · SSH 서버가 사용하는 포트와 root 로그인 정책을 확인하고(설정), Mac에서 그 포트로 실제 연결이 되는지 시험합니다(동작).

**② 실행 명령**

```bash
B sshd -T | grep -E '^(port|permitrootlogin) '
nc -zv -G 3 "${MACHINE}.orb.local" 20022
```

**③ 구성 요소**

*`sshd -t`와 `sshd -T`의 차이*

| 옵션 | 이름 | 하는 일 | 출력 |
|---|---|---|---|
| `-t` | test | 설정 파일의 문법과 키 파일을 검사 | 문제가 없으면 **아무것도 출력하지 않음** |
| `-T` | extended test | 검사 후, 모든 설정 파일을 합친 **최종 적용값**을 출력 | `키 값` 형식의 소문자 목록(수백 줄) |

`-t`는 설정을 바꾼 직후 "서비스를 재시작해도 안전한가"를 확인할 때(구성 참고), `-T`는 "실제로 어떤 값이 적용되는가"를 보여 줄 때(시연) 사용합니다. 둘 다 호스트 키를 읽기 때문에 root 권한이 필요해서 `B`로 실행합니다.

*1줄의 처리 순서*

1. `B sshd -T` — Machine 안에서 최종 설정 전체를 출력합니다.
2. `|` (파이프) — 앞 명령의 **출력**을 뒤 명령의 **입력**으로 연결합니다. 파이프는 `B` 밖에 있으므로 뒤쪽 `grep`은 **Mac에서** 실행됩니다.
3. `grep -E '…'` — 입력된 줄 중 패턴에 맞는 줄만 출력합니다.

| 요소 | 구분 | 의미 |
|---|---|---|
| `grep` | 명령어 | 글자 패턴과 일치하는 줄을 찾아 출력 |
| `-E` | 옵션 | 확장 정규표현식 사용. `(`, `\|`를 특별한 기호로 해석합니다 |
| `'…'` | 인자 | 패턴. 작은따옴표로 감싸 셸이 기호를 해석하지 못하게 합니다 |

*정규표현식 `^(port|permitrootlogin) ` 읽기*

| 기호 | 의미 |
|---|---|
| `^` | 줄의 맨 앞 |
| `(A\|B)` | A 또는 B |
| 끝의 공백 | 키 이름 바로 뒤에 공백이 와야 함. 이름이 더 긴 다른 키는 제외됩니다 |

즉 "`port ` 또는 `permitrootlogin `으로 **시작하는** 줄"만 남깁니다.

*2줄 — `nc -zv -G 3 "${MACHINE}.orb.local" 20022`* (Mac에서 실행)

| 요소 | 구분 | 의미 |
|---|---|---|
| `nc` | 명령어 | netcat. TCP 연결을 직접 열어 보는 도구 |
| `-z` | 옵션 | 데이터를 보내지 않고 연결 가능 여부만 확인 |
| `-v` | 옵션 | 결과를 문장으로 자세히 출력 |
| `-G 3` | 옵션 + 값 | 연결 시도를 3초까지만 기다림(macOS `nc`의 옵션) |
| `"${MACHINE}.orb.local"` | 인자(호스트) | `b4-lab.orb.local`. `{}`는 변수 이름이 `MACHINE`에서 끝남을 표시합니다 |
| `20022` | 인자(포트) | 연결할 TCP 포트 |

**④ 결과와 해석**

1줄 · 결과 종류: **설정 조회**

```text
port 20022
permitrootlogin no
```

SSH 서버가 TCP 20022에서 접속을 받고, root 계정의 원격 로그인은 거부하도록 설정되어 있습니다.

2줄 · 결과 종류: **실제 동작 확인**

```text
Connection to b4-lab.orb.local port 20022 [tcp/*] succeeded!
```

Mac에서 Machine의 20022번 포트까지 TCP 연결이 실제로 성립했습니다. 실패하면 `Connection refused`(포트에서 기다리는 프로그램 없음) 또는 `Operation timed out`(응답 없음, 방화벽 차단 등)이 나옵니다.

| 확인 방법 | 보여 주는 것 | 보여 주지 못하는 것 |
|---|---|---|
| `sshd -T` | SSH 서버가 **사용할** 설정값 | 실제로 네트워크를 통해 접속되는지 |
| `nc -zv` | 서버가 LISTEN 중이고 경로상 방화벽이 연결을 허용함 | SSH 로그인 성공 여부(인증은 시도하지 않음) |

> **구성 참고** · `systemctl enable --now ssh.service` — `enable`은 부팅 시 자동 시작 등록, `--now`는 지금 바로 시작까지 함께 수행합니다.

**⑤ 설명 포인트**

- `-T`는 "설정 확인", `nc`는 "실제 TCP 연결 확인"입니다. 둘을 함께 보여야 설정과 동작이 일치함을 증명할 수 있습니다.
- 파이프 뒤의 `grep`은 Mac에서 실행되어 긴 출력 중 필요한 두 줄만 고릅니다.

[↑ 실습 STEP 1](peer-review.md#step-1-ssh-원격-접속)

## STEP 2. 방화벽

> [실습 STEP 2로 돌아가기](peer-review.md#step-2-방화벽) · [미션 스토리 3/13][scene3]

**① 목적** · UFW 방화벽이 켜져 있는지, 기본 정책과 허용 포트가 무엇인지 확인합니다.

**② 실행 명령**

```bash
B ufw status verbose
```

**③ 구성 요소**

| 요소 | 구분 | 의미 |
|---|---|---|
| `ufw` | 명령어 | Ubuntu의 방화벽 관리 도구(Uncomplicated Firewall) |
| `status` | 하위 명령 | 현재 상태와 규칙 출력 |
| `verbose` | 하위 명령 인자 | 기본 정책과 로그 설정까지 자세히 출력 |

방화벽 상태는 root만 읽을 수 있어 `B`로 실행합니다.

**④ 결과와 해석** · 결과 종류: **설정 조회**

```text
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

`Logging`, `routed` 값은 환경에 따라 다를 수 있습니다. 핵심은 아래 용어입니다.

| 용어 | 의미 |
|---|---|
| `Status: active` | 방화벽이 켜져 있음 |
| `incoming` | 외부에서 이 서버로 **들어오는** 연결 |
| `outgoing` | 이 서버에서 외부로 **나가는** 연결 |
| `deny (incoming)` | 규칙에 없는 들어오는 연결은 모두 차단 |
| `allow (outgoing)` | 나가는 연결은 기본 허용 |
| `ALLOW IN` | 해당 포트로 들어오는 연결은 예외로 허용 |
| `DENY` | 해당 연결을 차단하는 규칙(이 환경에서는 개별 DENY 규칙 없이 기본 정책으로 차단) |
| `(v6)` | 같은 규칙의 IPv6 버전 |
| `# SSH` | 규칙을 만들 때 붙인 설명(comment) |

*방화벽 허용과 서비스 LISTEN의 차이*

| 구분 | 의미 | 확인 명령 |
|---|---|---|
| 방화벽 허용 | 문을 **열어 두었다** | `ufw status` |
| 서비스 LISTEN | 문 안에 **응답할 사람이 있다** | `ss -ltn` ([STEP 6](#step-6-agent-실행)) |

두 조건이 모두 맞아야 연결이 성공합니다. 실제로 Agent를 멈춘 상태에서 15034로 연결하면 방화벽은 통과하지만 기다리는 프로그램이 없어 `Connection refused`가 납니다. 반대로 허용 규칙이 없는 15035는 방화벽이 응답 없이 버려 timeout이 납니다.

> **구성 참고** · `ufw default deny incoming`(기본 정책 설정), `ufw allow 20022/tcp`(포트/프로토콜 허용). SSH 허용 규칙을 먼저 추가한 뒤 방화벽을 켜야 원격 관리 접속이 끊기지 않습니다.

**⑤ 설명 포인트**

- 기본은 모두 막고(`deny incoming`) 필요한 두 포트만 엽니다(최소 허용).
- 방화벽 허용은 "통로"일 뿐이고, 실제 서비스가 LISTEN해야 연결됩니다.

[↑ 실습 STEP 2](peer-review.md#step-2-방화벽)

## STEP 3. 사용자와 그룹

> [실습 STEP 3으로 돌아가기](peer-review.md#step-3-사용자와-그룹) · [미션 스토리 4/13][scene4]

**① 목적** · 세 계정이 역할에 맞는 그룹에 속해 있는지 확인합니다.

**② 실행 명령**

```bash
B getent group agent-common agent-core
```

구성 참고 명령(시연에서는 실행하지 않음):

```bash
useradd -m -s /bin/bash agent-dev
groupadd agent-core
usermod -aG agent-common,agent-core agent-dev
```

**③ 구성 요소**

*구성 명령*

| 요소 | 구분 | 의미 |
|---|---|---|
| `useradd` | 명령어 | 새 사용자 계정 생성 |
| `-m` | 옵션 | 홈 디렉터리(`/home/agent-dev`)도 함께 생성 |
| `-s /bin/bash` | 옵션 + 값 | 로그인 셸을 bash로 지정 |
| `agent-dev` | 인자 | 만들 계정 이름 |
| `groupadd agent-core` | 명령어 + 인자 | 새 그룹 생성 |
| `usermod` | 명령어 | 기존 계정 정보 수정 |
| `-G 그룹목록` | 옵션 + 값 | 보조 그룹 지정. 쉼표로 여러 개, 공백 없이 |
| `-a` | 옵션 | 기존 보조 그룹을 **유지한 채 추가**(append). `-G`와 함께 `-aG`로 씁니다 |

`-a` 없이 `-G`만 쓰면 기존 보조 그룹이 지정한 목록으로 **교체**되어 다른 그룹에서 빠질 수 있습니다.

*시연 명령*

| 요소 | 구분 | 의미 |
|---|---|---|
| `getent` | 명령어 | 시스템 정보 데이터베이스에서 항목 조회(get entries) |
| `group` | 인자(데이터베이스) | 그룹 정보를 조회 |
| `agent-common agent-core` | 인자(키) | 조회할 그룹 이름 두 개 |

**④ 결과와 해석** · 결과 종류: **설정 조회**

```text
agent-common:x:(GID):agent-admin,agent-dev,agent-test
agent-core:x:(GID):agent-admin,agent-dev
```

| 필드 | 예 | 의미 |
|---|---|---|
| 1 | `agent-core` | 그룹 이름 |
| 2 | `x` | 그룹 비밀번호 자리(사용하지 않음) |
| 3 | `(GID)` | 그룹 번호. 시스템은 이름 대신 번호로 권한을 판단합니다 |
| 4 | `agent-admin,agent-dev` | 보조 그룹으로 소속된 구성원 |

`agent-test`는 `agent-core`에 없으므로 STEP 4에서 키 디렉터리에 접근할 수 없습니다.

**⑤ 설명 포인트**

- 권한을 사람마다 주지 않고 그룹에 주면, 사람이 바뀌어도 그룹 소속만 조정하면 됩니다.
- `-aG`의 `-a`는 기존 소속을 지우지 않기 위한 안전장치입니다.

[↑ 실습 STEP 3](peer-review.md#step-3-사용자와-그룹)

## STEP 4. 디렉터리 접근 권한

> [실습 STEP 4로 돌아가기](peer-review.md#step-4-디렉터리-접근-권한) · [미션 스토리 5/13][scene5]

**① 목적** · 키 디렉터리의 권한 설정을 확인하고, 같은 `ls` 명령을 서로 다른 계정으로 실행해 실제 접근 결과를 비교합니다.

**② 실행 명령**

```bash
B getfacl -p /opt/agent-app/api_keys
B runuser -u agent-dev  -- ls /opt/agent-app/api_keys
B runuser -u agent-test -- ls /opt/agent-app/api_keys
```

구성 참고 명령(환경 구축 스크립트에서 실행됨):

```bash
install -d -o root -g agent-core -m 2770 /opt/agent-app/api_keys
setfacl -dm g:agent-core:rwx,m::rwx,o::--- /opt/agent-app/api_keys
```

**③ 구성 요소**

*`install` — 만들면서 소유자·그룹·권한을 한 번에 지정*

| 요소 | 구분 | 의미 |
|---|---|---|
| `install` | 명령어 | 파일 복사 또는 디렉터리 생성과 동시에 속성 지정 |
| `-d` | 옵션 | 파일이 아니라 디렉터리를 생성 |
| `-o root` | 옵션 + 값 | 소유자(owner) |
| `-g agent-core` | 옵션 + 값 | 소유 그룹(group) |
| `-m 2770` | 옵션 + 값 | 권한(mode) |

*권한 숫자 `2770` 읽기*

| 자리 | 값 | 의미 |
|---|---|---|
| 1 | `2` | setgid. 안에서 만든 파일이 디렉터리의 그룹(`agent-core`)을 물려받음 |
| 2 | `7` | 소유자: 읽기(4)+쓰기(2)+실행/진입(1) = `rwx` |
| 3 | `7` | 그룹: `rwx` |
| 4 | `0` | 그 밖의 사용자(other): 권한 없음 `---` |

*ACL 명령*

| 요소 | 구분 | 의미 |
|---|---|---|
| `setfacl` | 명령어 | ACL(접근 제어 목록) 설정 |
| `-d` | 옵션 | **기본(default) ACL** 설정. 앞으로 안에 만들어질 파일에 적용 |
| `-m 규칙` | 옵션 + 값 | 규칙 추가·수정. `g:agent-core:rwx`는 그룹 agent-core에 rwx, `m::rwx`는 최대 허용치(mask), `o::---`는 그 밖의 사용자 권한 없음 |
| `getfacl` | 명령어 | ACL 조회 |
| `-p` | 옵션 | 경로 맨 앞의 `/`를 지우지 않고 그대로 표시 |

*`runuser -u 계정 -- 명령` — 다른 계정으로 실행*

| 요소 | 구분 | 의미 |
|---|---|---|
| `runuser` | 명령어 | root가 다른 계정의 권한으로 명령을 실행. 비밀번호를 묻지 않으며 root만 쓸 수 있어 `B`가 필요합니다 |
| `-u agent-dev` | 옵션 + 값 | 실행할 계정 |
| `--` | 구분 기호 | "`runuser`의 옵션은 여기까지". 뒤의 내용은 실행할 명령으로 넘깁니다 |
| `ls 경로` | 명령어 + 인자 | 디렉터리 안 파일 이름 목록 출력 |

처리 순서: Mac의 `B` → Machine의 `sudo`(root) → `runuser`(agent-dev로 전환) → `ls` 실행. 따라서 `ls`는 root가 아니라 **agent-dev의 권한**으로 판정받습니다.

**④ 결과와 해석**

1줄 · 결과 종류: **설정 조회** (주요 줄만 표시)

```text
# file: /opt/agent-app/api_keys
# owner: root
# group: agent-core
# flags: -s-
…
default:group:agent-core:rwx
…
```

| 줄 | 의미 |
|---|---|
| `# flags: -s-` | setgid가 켜져 있음(`2770`의 `2`) |
| `default:` 로 시작하는 줄 | 새로 만들 파일에 적용할 기본 ACL |
| `default:group:agent-core:rwx` | 안에 새로 만든 파일·디렉터리에 `group:agent-core` 항목이 복사됨. 실제 권한은 아래 *기본 ACL 상속과 파일 생성 권한* 참고 |

2~3줄 · 결과 종류: **실제 동작 확인**

```text
secret.key
ls: cannot open directory '/opt/agent-app/api_keys': Permission denied
```

| 계정 | 결과 | 이유 |
|---|---|---|
| agent-dev | `secret.key` 출력 | agent-core 구성원 → 그룹 권한 `rwx` 적용 |
| agent-test | `Permission denied` | agent-core 구성원이 아님 → other 권한 `---` 적용 |

`Permission denied`는 오류가 아니라 **의도한 차단이 작동했다는 증거**입니다.

*기본 ACL 상속과 파일 생성 권한*

새 파일의 권한은 두 가지가 함께 정합니다.

1. **생성 권한** — 파일을 만드는 프로그램이 요청하는 권한. 일반 파일은 보통 `rw-rw-rw-`(0666), 디렉터리는 `rwxrwxrwx`(0777)이며, 프로그램에 따라 더 좁게 요청하기도 합니다(예: `mktemp`는 0600).
2. **상속되는 기본 ACL** — 상위 디렉터리에 기본 ACL이 있으면 새 항목은 그 항목들을 물려받고, 이때 **umask는 적용되지 않습니다**. 대신 생성 권한이 상속된 ACL의 상한이 됩니다(그룹 쪽은 `mask`가 생성 권한의 그룹 자리로 제한됨).

| 새로 만드는 것 | 생성 권한 | 상속 결과 | agent-core 구성원의 실제 권한 |
|---|---|---|---|
| 일반 파일(편집기, `touch`, `>` 등) | 0666 | `group:agent-core:rwx`, `mask::rw-` | 읽기·쓰기 `rw-` |
| 하위 디렉터리(`mkdir`) | 0777 | `group:agent-core:rwx`, `mask::rwx` | 모두 `rwx`, 기본 ACL도 다시 상속 |
| 0600으로 만드는 파일(`mktemp` 등) | 0600 | `mask::---` | 권한 없음 |

즉 기본 ACL은 **생성 권한이 허용하는 범위 안에서** 그룹 권한을 보장합니다. 기본 ACL에 `x`가 있어도 0666으로 만든 파일에 실행 권한이 생기지는 않고, 프로그램이 좁게 요청한 권한을 넓히지도 않습니다. setgid는 새 항목의 **소유 그룹**을 `agent-core`로, 기본 ACL은 그 **권한 항목**을 정한다는 점이 다릅니다.

**⑤ 설명 포인트**

- `2770`은 "소유자·그룹만 접근, 새 파일은 그룹 상속"을 뜻합니다.
- 기본 ACL이 있으면 umask 대신 생성 권한과 상속 ACL로 새 파일 권한이 정해집니다. 그래서 umask가 `022`여도 일반 파일은 agent-core 구성원이 읽고 쓸 수 있습니다.
- 같은 명령을 계정만 바꿔 실행해 권한 설계를 실제 결과로 비교합니다.

[↑ 실습 STEP 4](peer-review.md#step-4-디렉터리-접근-권한)

## STEP 5. 환경변수

> [실습 STEP 5로 돌아가기](peer-review.md#step-5-환경변수) · [미션 스토리 6/13][scene6]

**① 목적** · Agent가 사용할 다섯 개 설정값이 설정 파일에 들어 있는지 확인합니다.

**② 실행 명령**

```bash
B grep -E '^AGENT_(HOME|PORT|UPLOAD_DIR|KEY_PATH|LOG_DIR)=' /etc/default/agent-app
```

**③ 구성 요소**

`grep -E`와 정규표현식의 기본 기호는 [STEP 1](#step-1-ssh-원격-접속)과 같습니다. 이번에는 파일 경로를 인자로 주어 파일을 직접 검색합니다.

| 요소 | 의미 |
|---|---|
| `^AGENT_` | 줄 맨 앞이 `AGENT_`로 시작 |
| `(HOME\|PORT\|UPLOAD_DIR\|KEY_PATH\|LOG_DIR)` | 다섯 이름 중 하나 |
| `=` | 이름 바로 뒤에 `=`가 와야 함 |
| `/etc/default/agent-app` | 검색할 파일(인자) |

`^`가 있으므로 `#`으로 시작하는 주석 줄은 제외되고, 패턴에 없는 `AGENT_PROCESS_PATTERN` 줄도 제외됩니다.

*설정 파일이 환경변수가 되는 과정*

설정 파일은 `KEY=VALUE` 형식의 **글자일 뿐**입니다. 프로그램이 값을 쓰려면 셸이 이 파일을 읽어 환경변수로 만들어야 합니다.

```bash
set -a
. /etc/default/agent-app
set +a
```

| 명령 | 의미 |
|---|---|
| `set -a` | 이후 선언되는 변수를 모두 자동으로 `export` |
| `. 파일` | `source 파일`과 같음. 파일 내용을 **현재 셸에서** 실행해 변수를 선언 |
| `set +a` | 자동 export를 끔 |

파일에 `export`를 적지 않고 `set -a`를 쓰는 이유는 같은 파일을 systemd의 `EnvironmentFile=` 형식으로도 쓸 수 있게 하기 위해서입니다. 이 세 줄은 STEP 6의 `demo-agent.sh`와 STEP 7의 `monitor.sh` 안에서 실행됩니다.

| 구분 | 설정 파일 | 환경변수 |
|---|---|---|
| 위치 | 디스크의 파일 | 실행 중인 프로세스의 메모리 |
| 수명 | 지우기 전까지 유지 | 프로세스가 끝나면 사라짐 |
| 전달 | 읽어야만 반영 | 자식 프로세스에 자동으로 물려줌 |

**④ 결과와 해석** · 결과 종류: **설정 조회**

```text
AGENT_HOME=/opt/agent-app
AGENT_PORT=15034
AGENT_UPLOAD_DIR=/opt/agent-app/upload_files
AGENT_LOG_DIR=/var/log/agent-app
AGENT_KEY_PATH=/opt/agent-app/api_keys
```

`grep`은 파일에 적힌 순서대로 출력합니다. `AGENT_KEY_PATH`는 키 파일이 아니라 키가 들어 있는 **디렉터리** 경로입니다. 이 결과는 파일 내용이며, Agent가 실제로 이 값을 받았는지는 STEP 6의 시작 점검으로 확인합니다.

**⑤ 설명 포인트**

- 설정을 한 파일에 모아 두고, 실행하는 쪽이 `set -a`와 `.`으로 명시적으로 읽습니다. 셸 초기화 파일(`.bashrc`)에 의존하지 않으므로 cron처럼 로그인하지 않는 실행에서도 같은 값을 씁니다.

[↑ 실습 STEP 5](peer-review.md#step-5-환경변수)

## STEP 6. Agent 실행

> [실습 STEP 6으로 돌아가기](peer-review.md#step-6-agent-실행) · [미션 스토리 7/13][scene7]

**① 목적** · 제공 Agent를 운영 계정 권한으로 기동하고, 프로세스(PID)와 15034 포트의 LISTEN 상태를 확인합니다.

**② 실행 명령**

```bash
# 터미널 1
./scripts/demo-agent.sh --machine "$MACHINE" start
# 터미널 2 (터미널 1에 출력된 DEMO_RUN=… 줄을 먼저 붙여 넣음)
./scripts/demo-agent.sh --machine "$MACHINE" status
```

**③ 구성 요소**

| 요소 | 구분 | 의미 |
|---|---|---|
| `./scripts/demo-agent.sh` | 명령어 | 저장소의 시연 스크립트. `./`는 "현재 디렉터리 기준 경로" |
| `--machine "$MACHINE"` | 옵션 + 값 | 대상 Machine. 생략하면 `b4-lab` |
| `start` / `status` / `stop` | 인자(동작) | 기동 / 상태 조회 / 종료([전체 정리](#전체-정리)) |

스크립트는 Mac에서 시작해 `orb -m … sudo bash -s` 로 Machine 안의 root 셸에 실제 작업 내용을 보냅니다(`-s`: 스크립트를 표준 입력에서 읽음).

*`start`의 처리 순서*

1. 기존 Agent 프로세스와 15034 리스너를 조회합니다. 하나라도 있으면 기동을 중단합니다(중복 실행 방지).
2. 아래 명령으로 Agent를 기동합니다.

```text
runuser -u agent-admin -- env -i --default-signal=INT PATH=/usr/bin:/bin HOME=/home/agent-admin \
  setsid --fork --wait bash -c '…' _ /opt/agent-app/bin/agent-app-linux-x86
```

| 요소 | 의미 |
|---|---|
| `runuser -u agent-admin --` | 운영 계정 권한으로 실행([STEP 4](#step-4-디렉터리-접근-권한)) |
| `env -i` | 환경변수를 **모두 비운 뒤** 뒤에 적은 `PATH`, `HOME`만 설정. root 셸의 값이 섞이지 않습니다 |
| `--default-signal=INT` | 중단 신호(SIGINT)를 기본 동작으로 되돌림. 나중에 `stop`의 종료 요청이 무시되지 않게 합니다 |
| `setsid` | 새 **세션**과 그 안의 새 **프로세스 그룹**을 만들어 실행. 시작한 프로세스가 세션 리더이자 그룹 리더가 됩니다([전체 정리](#전체-정리)) |
| `--fork` | 새 프로세스를 만들어 세션을 시작 |
| `--wait` | Agent가 끝날 때까지 기다림. 그래서 터미널 1은 Agent 출력 화면으로 유지됩니다 |
| `bash -c '…'` 내부 | `cd $HOME` → `set -a; . /etc/default/agent-app; set +a`([STEP 5](#step-5-환경변수)) → 시연 식별자 UUID 생성 → `DEMO_RUN=PID:UUID` 출력 → `exec`로 Agent 실행 |

`exec`는 현재 프로세스를 Agent로 **바꿔치기**하므로 PID가 그대로 유지됩니다. 그래서 `DEMO_RUN`의 PID는 Agent의 PID이면서 세션 번호(SID)와 프로세스 그룹 번호(PGID)와도 같습니다. 터미널 2에 `DEMO_RUN=…` 줄을 붙여 넣는 것은 그 값으로 셸 변수 `DEMO_RUN`을 만드는 변수 대입입니다. `stop`은 PID와 UUID를 모두 확인하므로 한 줄 전체를 복사해야 하며, PID만 있으면 실패합니다.

*`status`가 내부에서 실행하는 조회 명령*

```text
pgrep -af -- '^([^[:space:]]*/)?agent-app-linux-x86([[:space:]]|$)'
ss -Hltnp 'sport = :15034'
```

| 요소 | 구분 | 의미 |
|---|---|---|
| `pgrep` | 명령어 | 조건에 맞는 프로세스의 PID 검색 |
| `-a` | 옵션 | PID와 함께 전체 명령줄 출력 |
| `-f` | 옵션 | 프로세스 이름이 아니라 **전체 명령줄**을 패턴과 비교 |
| `--` | 구분 기호 | 옵션 끝 |
| 패턴 | 인자 | 명령줄 첫 단어가 `…/agent-app-linux-x86`인 것만. 이 이름을 단순히 언급하는 다른 명령은 제외 |
| `ss` | 명령어 | 소켓(네트워크 연결) 상태 조회 |
| `-H` | 옵션 | 제목 줄 생략 |
| `-l` | 옵션 | LISTEN(연결 대기) 중인 소켓만 |
| `-t` | 옵션 | TCP만 |
| `-n` | 옵션 | 포트를 이름 대신 숫자로 표시 |
| `-p` | 옵션 | 소켓을 가진 프로세스 이름과 PID 표시. 다른 계정의 프로세스는 root만 볼 수 있습니다 |
| `'sport = :15034'` | 인자(필터) | 로컬(source) 포트가 15034인 소켓만 |

`pgrep`은 찾은 것이 없으면 종료 코드 1을 냅니다. 스크립트는 이를 "프로세스 없음"으로 처리하고, 2 이상만 조회 실패로 봅니다.

**④ 결과와 해석**

터미널 1(`start`) · 결과 종류: **실제 동작 확인**

```text
DEMO_RUN=(PID):(UUID)
[1/5] … [OK]
…
[5/5] … [OK]
All Boot Checks Passed!
Agent READY
```

Agent가 환경변수, 키 파일 등 시작 점검 다섯 단계를 통과하고 연결을 받을 준비가 되었습니다.

터미널 2(`status`) · 결과 종류: **실제 동작 확인** (PID는 예시)

```text
Agent 프로세스
180046 /opt/agent-app/bin/agent-app-linux-x86
180047 /opt/agent-app/bin/agent-app-linux-x86
TCP 15034
LISTEN 0 (대기열) 0.0.0.0:15034 0.0.0.0:* users:(("agent-app-linux",pid=180047,fd=(번호)))
```

| 항목 | 해석 |
|---|---|
| PID | 프로세스 고유 번호. Agent는 부모·자식 두 프로세스로 실행될 수 있습니다 |
| `LISTEN` | 연결을 기다리는 상태 |
| `0.0.0.0:15034` | 모든 IPv4 주소의 15034에서 대기(외부 접속 가능). `127.0.0.1`이면 내부 전용입니다 |
| `pid=180047` | 이 소켓을 가진 프로세스. **프로세스 목록의 PID와 일치**해야 Agent가 포트를 사용 중이라고 말할 수 있습니다 |

`users:(("agent-app-linux"…`의 이름이 잘려 보이는 것은 Linux가 프로세스 이름을 15자까지만 저장하기 때문입니다. 이미 Agent가 실행 중이거나 다른 프로그램이 15034를 쓰고 있으면 `start`는 `[FAIL] 기존 Agent 또는 TCP 15034 리스너가 있어…`를 출력하고 기동하지 않습니다.

> **구성 참고** · `install -o root -g agent-core -m 0750 원본 /opt/agent-app/bin/agent-app-linux-x86` — 제공 바이너리를 root 소유, agent-core 그룹 실행 가능(`750`)으로 배치합니다. `install`의 옵션은 [STEP 4](#step-4-디렉터리-접근-권한)와 같습니다.

**⑤ 설명 포인트**

- 프로세스가 있다는 것(PID)과 포트를 쓰고 있다는 것(LISTEN)은 별개입니다. 소켓 소유 PID가 Agent PID와 같아야 "Agent가 15034에서 서비스 중"이라고 말할 수 있습니다.
- `env -i`와 `runuser`로 운영 계정·정해진 환경변수만으로 실행해, cron과 같은 조건을 재현합니다.

[↑ 실습 STEP 6](peer-review.md#step-6-agent-실행)

## STEP 7. 모니터링 스크립트

> [실습 STEP 7로 돌아가기](peer-review.md#step-7-모니터링-스크립트) · [미션 스토리 8/13][scene8]

**① 목적** · `monitor.sh`의 소유자·권한을 확인하고, 운영 계정으로 한 번 실행해 점검 결과와 종료 코드를 확인합니다.

**② 실행 명령**

```bash
B stat -c '%U:%G %a %n' /opt/agent-app/bin/monitor.sh
monitor_demo() {
  local rc=0
  B runuser -u agent-admin -- env -i PATH=/usr/bin:/bin MONITOR_LOG_FILE="${DEMO_LOG:?}" \
    "$@" /opt/agent-app/bin/monitor.sh || rc=$?
  printf 'MONITOR_EXIT=%s\n' "$rc"
}
DEMO_LOG=$(B runuser -u agent-admin -- mktemp /tmp/b4-peer-monitor.XXXXXX) && monitor_demo
```

**③ 구성 요소**

*`stat -c '형식' 파일`*

| 요소 | 의미 |
|---|---|
| `stat` | 파일의 상세 정보(소유자, 권한, 크기, inode 등) 조회 |
| `-c '형식'` | 원하는 정보만 지정한 형식으로 출력 |
| `%U` | 소유자 이름 |
| `%G` | 그룹 이름 |
| `%a` | 권한(숫자) |
| `%n` | 파일 이름 |
| `%i` | inode 번호([상세 실습 안내서 6단계](peer-review-details.md#6-cron과-로그-관리)에서 사용) |

*마지막 줄의 처리 순서*

1. `$( … )` — 괄호 안 명령을 실행하고 그 **출력 글자**를 그 자리에 넣습니다(명령 치환).
2. `B runuser -u agent-admin -- mktemp /tmp/b4-peer-monitor.XXXXXX` — 운영 계정으로 임시 파일을 만듭니다. `mktemp`는 `XXXXXX`를 무작위 글자 6개로 바꾼 **새 파일**을 만들고(본인만 읽기·쓰기 가능) 그 경로를 출력합니다.
3. `DEMO_LOG=…` — 출력된 경로를 Mac의 셸 변수 `DEMO_LOG`에 저장합니다.
4. `&&` — 앞 명령이 **성공했을 때만** 뒤 명령을 실행합니다. 임시 파일을 만들지 못하면 점검도 하지 않습니다.
5. `monitor_demo` — 아래 함수를 실행합니다.

*`monitor_demo` 함수의 동작*

| 줄 | 의미 |
|---|---|
| `local rc=0` | 함수 안에서만 쓰는 변수 `rc`를 0으로 시작 |
| `runuser -u agent-admin --` | cron과 같은 운영 계정으로 실행 |
| `env -i PATH=/usr/bin:/bin` | 환경변수를 비우고 최소 `PATH`만 설정. cron처럼 환경변수가 거의 없는 조건에서도 `monitor.sh`가 스스로 설정 파일을 읽는지 확인 |
| `MONITOR_LOG_FILE="${DEMO_LOG:?}"` | 기록 파일을 운영 로그 대신 임시 로그로 지정. `:?`는 `DEMO_LOG`가 비어 있으면 **오류를 내고 실행을 멈추는** 안전장치입니다 |
| `\` | 줄이 다음 줄로 이어짐 |
| `"$@"` | 함수 뒤에 적은 인자를 그대로 전달. 인자가 없으면 아무것도 추가되지 않음. [STEP 8](#step-8-장애와-경고-판정)에서 환경변수를 더할 때 사용 |
| `\|\| rc=$?` | 앞 명령이 실패(0이 아닌 종료 코드)했을 때만 그 종료 코드를 `rc`에 저장 |
| `printf 'MONITOR_EXIT=%s\n' "$rc"` | `%s` 자리에 `rc` 값을 넣어 출력. `\n`은 줄바꿈 |

*종료 코드와 `$?`*

모든 명령은 끝날 때 **종료 코드**(exit code)라는 숫자를 남깁니다. `0`은 성공, 그 밖의 숫자는 실패나 특정 상태를 뜻합니다. `$?`는 **바로 직전 명령의 종료 코드**입니다. `monitor.sh`의 종료 코드는 `runuser`, `sudo`, `orb`를 거쳐 Mac까지 그대로 전달되므로, Mac에서 `$?`로 판정 결과를 숫자로 받을 수 있습니다. 숫자별 의미는 [STEP 8](#step-8-장애와-경고-판정)에 있습니다.

*`MONITOR_EXIT` 값과 함수 자체의 종료 코드*

| 구분 | 값 | 확인 방법 |
|---|---|---|
| `MONITOR_EXIT=` 뒤의 숫자 | `monitor.sh`의 종료 코드(`rc`). 판정 결과 0·1·2 | 화면 출력 |
| `monitor_demo` 함수의 종료 코드 | 함수의 마지막 명령 `printf`의 종료 코드. 출력에 성공하면 **판정과 관계없이 0** | 함수 실행 직후 `$?` |

`|| rc=$?`가 `monitor.sh`의 실패 코드를 변수로 옮겨 담기 때문에 함수는 장애를 확인해도 실패로 끝나지 않습니다. 따라서 판정 결과는 `$?`가 아니라 출력된 `MONITOR_EXIT` 값으로 읽습니다. [전체 정리](#전체-정리)의 `stop … && monitor_demo`에서 `&&`가 확인하는 것도 `stop`의 성공 여부이지 점검 결과가 아닙니다.

*임시 로그의 역할* · 시연 결과가 cron이 매분 쓰는 운영 로그(`monitor.log`)에 섞이지 않도록 별도 파일에 기록합니다. STEP 8과 [전체 정리](#전체-정리)의 수동 점검도 이 파일에 기록하며, 시연이 끝나면 삭제합니다.

**④ 결과와 해석**

1줄 · 결과 종류: **설정 조회**

```text
agent-dev:agent-core 750 /opt/agent-app/bin/monitor.sh
```

소유자 agent-dev는 `rwx`, 그룹 agent-core는 `r-x`(읽기·실행), 그 밖의 사용자는 권한이 없습니다. agent-admin은 agent-core 구성원이므로 **그룹 권한으로 실행만** 할 수 있고 수정은 할 수 없습니다.

마지막 줄 · 결과 종류: **실제 동작 확인** (주요 줄만 표시)

```text
(시각) [OK] PROCESS agent process matched pattern '^/opt/agent-app/bin/agent-app-linux-x86' pid=[180046 180047]
(시각) [OK] PORT tcp/15034 LISTEN on 0.0.0.0 [0.0.0.0:15034], owner pid=[180047] matches agent pid=[180046 180047]
(시각) [OK] FIREWALL ufw active (checked via sudo)
(시각) [OK] CPU usage=…% (threshold 20%)
(시각) [OK] MEM usage=…% (…) (threshold 10%)
(시각) [OK] DISK usage=…% path=/ mount=/ (threshold 80%)
(시각) [INFO] LOG record appended to /tmp/b4-peer-monitor.(6글자): PID:180047 CPU:…
(시각) [INFO] SUMMARY result=HEALTHY exit=0 fail=0 pending=0 warning=0 unknown=0 error=0 log=/tmp/b4-peer-monitor.(6글자)
MONITOR_EXIT=0
```

| 줄 | 해석 |
|---|---|
| `[OK] PROCESS` | Agent 프로세스를 찾음 |
| `[OK] PORT … owner pid … matches` | 15034 소켓 소유 PID가 Agent PID 목록에 있음 |
| `[OK] FIREWALL` | UFW가 켜져 있음 |
| CPU·MEM·DISK | **Ubuntu Linux 환경 전체**의 사용률이 임계값 이하 |
| `SUMMARY result=HEALTHY exit=0` | 최종 판정 정상 |
| `MONITOR_EXIT=0` | 변수 `rc`에 저장된 **`monitor.sh`의** 종료 코드가 0 |

*CPU·MEM·DISK의 측정 범위* · Mac 호스트 전체나 Agent 개별 프로세스의 사용률이 아니라 Linux 시스템 전체의 사용률입니다. OrbStack이 Ubuntu 환경에 노출하는 시스템 자원 정보를 기준으로 합니다.

| 항목 | 읽는 곳 | 범위 |
|---|---|---|
| CPU | `/proc/stat`의 `cpu` 줄(1초 간격 두 번) | 모든 CPU 코어의 합계 |
| MEM | `/proc/meminfo`의 `MemTotal`·`MemAvailable` | 시스템 전체 메모리 |
| DISK | `df -Pk /` | `/` 파일 시스템 전체 |

> **구성 참고** · `install -o agent-dev -g agent-core -m 0750 bin/monitor.sh /opt/agent-app/bin/monitor.sh` — 위 권한으로 스크립트를 배치합니다.

**⑤ 설명 포인트**

- `750` 권한과 그룹 소속 덕분에 운영 계정은 실행만 가능하고 스크립트를 고칠 수 없습니다.
- `env -i`로 cron과 비슷한 빈 환경을 만들고, `${DEMO_LOG:?}`로 운영 로그에 시연 기록이 섞이는 것을 막습니다.
- PROCESS·PORT는 Agent를, CPU·MEM·DISK는 서버 전체를 점검합니다. 자원 값만으로 Agent가 많이 쓴다고 말할 수는 없습니다.
- 화면의 `SUMMARY … exit=`와 `MONITOR_EXIT`가 같은 값임을 보여 줍니다. 이 값은 `monitor.sh`의 종료 코드이며, `monitor_demo` 함수 자체는 출력에 성공하면 0으로 끝납니다.

[↑ 실습 STEP 7](peer-review.md#step-7-모니터링-스크립트)

## STEP 8. 장애와 경고 판정

> [실습 STEP 8로 돌아가기](peer-review.md#step-8-장애와-경고-판정) · [미션 스토리 9/13][scene9]

**① 목적** · 운영 계정의 sudo 권한이 방화벽 조회 한 가지로 제한되어 있는지 확인하고, Agent를 실행한 채 경고(WARNING)가 최종 판정에 주는 영향을 확인합니다.

**② 실행 명령**

```bash
orb -m "$MACHINE" sudo -l -U agent-admin
monitor_demo MONITOR_MEM_WARN=1
```

**③ 구성 요소**

*1줄 — `sudo -l -U agent-admin`*

| 요소 | 구분 | 의미 |
|---|---|---|
| `orb -m "$MACHINE" sudo` | 명령어 | `B`와 같은 방식. 여기서는 `-l`이 `sudo` 자신의 옵션임을 드러내기 위해 풀어 썼습니다 |
| `-l` | 옵션 | sudo로 실행할 수 있는 명령 목록 출력(list) |
| `-U agent-admin` | 옵션 + 값 | 자신이 아닌 **다른 계정**의 목록을 조회 |

*2줄 — `monitor_demo MONITOR_MEM_WARN=1`*

| 요소 | 의미 |
|---|---|
| `monitor_demo` | [STEP 7](#step-7-모니터링-스크립트)에서 선언한 함수. 기록도 같은 시연용 로그에 남김 |
| `MONITOR_MEM_WARN=1` | 함수에 넘기는 **인자**. 함수 안의 `"$@"` 자리에 들어가 `env`가 환경변수로 설정. 메모리 경고 임계값을 10% 대신 1%로 지정 |

이 값은 이번 명령으로 시작한 `monitor.sh`에만 전달되므로 설정 파일과 cron 점검은 바뀌지 않습니다. `MONITOR_MEM_WARN=1 monitor_demo`처럼 앞에 적으면 함수 안의 `env -i`가 환경변수를 비워 적용되지 않습니다. 임계값은 0~100 사이의 소수도 쓸 수 있어, 사용률이 1% 이하이면 `0.1`처럼 더 낮춥니다.

**④ 결과와 해석**

1줄 · 결과 종류: **설정 조회**

```text
User agent-admin may run the following commands on b4-lab:
    (root) NOPASSWD: /usr/sbin/ufw status
```

`Matching Defaults entries…` 같은 기본 설정 줄이 앞에 함께 나올 수 있습니다. 핵심은 허용 명령 줄입니다.

| 부분 | 의미 |
|---|---|
| `(root)` | root 권한으로 실행 |
| `NOPASSWD:` | 비밀번호 없이 실행(cron에는 입력할 사람이 없음) |
| `/usr/sbin/ufw status` | **인자까지 정확히 일치**하는 이 명령 하나만 허용. `ufw disable`, `ufw status verbose`는 거부 |

2줄 · 결과 종류: **실제 동작 확인** (주요 줄만 표시)

```text
(시각) [OK] PROCESS agent process matched pattern …
(시각) [OK] PORT tcp/15034 LISTEN on 0.0.0.0 …
(시각) [WARNING] MEM usage=…% (raw …) (…) > threshold 1%
(시각) [INFO] LOG record appended to /tmp/b4-peer-monitor.(6글자): PID:(PID) CPU:…% MEM:…% DISK_USED:…%
(시각) [INFO] SUMMARY result=HEALTHY exit=0 fail=0 pending=0 warning=1 unknown=0 error=0 …
MONITOR_EXIT=0
```

`warning=1`이지만 `fail=0`·`pending=0`·`error=0`이므로 `HEALTHY`, 종료 코드 0입니다. Agent가 순간적으로 CPU를 많이 쓰면 CPU 경고가 함께 나와 `warning=2`가 될 수 있으며, 이때도 종료 코드는 0입니다.

*판정 수준*

| 수준 | 조건 | 최종 결과에 미치는 영향 |
|---|---|---|
| `OK` | 점검 통과 | 없음 |
| `WARNING` | 방화벽 비활성, CPU > 20%, MEM > 10%, DISK > 80% | 경고만 표시. **판정은 그대로 HEALTHY** |
| `UNKNOWN` | sudo 거부 등으로 방화벽 상태를 읽을 수 없음 | 없음 |
| `FAIL` | Agent 프로세스 없음, 15034 LISTEN 없음, `0.0.0.0`이 아닌 주소에서만 LISTEN, 소켓 소유 PID가 Agent가 아님 | 1개 이상이면 **UNHEALTHY(1)** |
| `PENDING` | 정상인지 **확인할 수 없음**: 프로세스 식별 패턴 미설정, IPv6 와일드카드(`[::]`)에서만 LISTEN, 소켓 소유 PID가 보이지 않음 | 1개 이상이면 **UNHEALTHY(1)**. FAIL과 같게 취급 |
| `ERROR` | 설정 파일 없음, 필요한 명령 없음, 수집 실패, 로그 기록 실패 등 점검 도구 자체의 문제 | FAIL·PENDING이 하나도 없을 때만 **MONITOR_ERROR(2)** |

임계값은 "초과"(`>`)로 비교하므로 정확히 20%인 CPU는 경고가 아닙니다.

*최종 판정과 종료 코드*

| 종료 코드 | `SUMMARY result=` | 의미 |
|---|---|---|
| `0` | `HEALTHY` | FAIL·PENDING·ERROR가 모두 0개. WARNING·UNKNOWN은 있을 수 있음 |
| `1` | `UNHEALTHY` | FAIL 또는 PENDING이 1개 이상. ERROR가 함께 있어도 1 |
| `2` | `MONITOR_ERROR` | FAIL·PENDING은 0개이고 ERROR가 1개 이상 |

판정 순서는 `monitor.sh`의 `verdict` 함수와 같습니다. ① FAIL+PENDING이 있으면 1 → ② 없고 ERROR가 있으면 2 → ③ 둘 다 없으면 0. 단, 필요한 명령이 없거나 설정 파일·설정값이 잘못되면 스크립트는 Agent 점검 **전에** 끝나므로, Agent 상태와 관계없이 2가 됩니다(이 경우 로그 기록도 남지 않음).

*경고가 남는 곳* · `[WARNING]` 줄은 표준 출력, 즉 터미널에만 나옵니다. 로그 파일에는 공식 형식의 측정값 한 줄만 기록됩니다. cron은 표준 출력을 `/dev/null`로 버리므로 자동 점검 중의 경고 판정은 저장되지 않습니다([README §7](../README.md#7-구현-범위와-한계)).

UFW 비활성 경고는 시연 중 방화벽을 끄지 않기 위해 기존 검증 결과로 설명합니다. `FAIL`은 [전체 정리](#전체-정리)에서 Agent를 종료해 확인합니다.

**⑤ 설명 포인트**

- 운영 계정의 sudo는 `ufw status` 한 명령으로 제한해, 점검에 필요한 권한만 줍니다(최소 권한).
- 경고(WARNING)는 종료 코드를 바꾸지 않습니다. 장애(FAIL)뿐 아니라 정상임을 확인할 수 없는 경우(PENDING)도 종료 코드 1입니다.
- 임계값 변경은 이번 실행에만 적용되므로 시연 후 되돌릴 설정이 없습니다.

[↑ 실습 STEP 8](peer-review.md#step-8-장애와-경고-판정)

## STEP 9. 로그 기록

> [실습 STEP 9로 돌아가기](peer-review.md#step-9-로그-기록) · [미션 스토리 10/13][scene10]

**① 목적** · cron이 매분 쌓은 실제 운영 로그의 내용, 누적된 양, 크기와 권한을 확인합니다. 모두 읽기만 하는 명령이라 로그를 바꾸지 않습니다.

**② 실행 명령**

```bash
orb -m "$MACHINE" sudo less "$MONITOR_LOG"
B tail -n 10 "$MONITOR_LOG"
B wc -l "$MONITOR_LOG"
B ls -lh "$MONITOR_LOG"
```

**③ 구성 요소**

| 요소 | 구분 | 의미 |
|---|---|---|
| `less` | 명령어 | 파일을 한 화면씩 보여 주는 열람 프로그램. 내용을 수정하지 않음 |
| `tail -n 10` | 명령어 + 옵션 | 파일의 마지막 10줄 출력 |
| `wc -l` | 명령어 + 옵션 | 줄 수(line count) 세기. 점검 한 번이 한 줄이므로 누적 기록 수와 같음 |
| `ls -lh` | 명령어 + 옵션 | `-l`은 권한·소유자·크기·수정 시각을 함께 표시, `-h`는 크기를 `K`·`M` 단위로 표시 |
| `"$MONITOR_LOG"` | 인자 | STEP 0에서 저장한 운영 로그 경로 |

*`less` 조작 키*

| 키 | 동작 |
|---|---|
| `Space` / `b` | 다음 화면 / 이전 화면 |
| `G` / `g` | 마지막 줄 / 첫 줄 |
| `/글자` + Enter | 검색(`n`은 다음 결과) |
| **`q`** | **종료** |

*`less`에 `B`를 쓰지 않는 이유* · `B`는 `</dev/null`로 키보드 대신 빈 입력을 연결합니다([STEP 0](#step-0-linux-서버-준비)). 조회만 하고 끝나는 명령에는 문제가 없지만, `less`는 키 입력을 받아야 하므로 `q`가 전달되지 않아 멈추거나 로그 전체가 한꺼번에 출력될 수 있습니다. 그래서 입력을 막지 않는 `orb -m "$MACHINE" sudo`로 직접 실행합니다.

*`DEMO_LOG`와 `MONITOR_LOG`의 차이*

| 구분 | `DEMO_LOG` | `MONITOR_LOG` |
|---|---|---|
| 경로 | `/tmp/b4-peer-monitor.(6글자)` | `/var/log/agent-app/monitor.log` |
| 만든 방법 | 시연 중 `mktemp` | 환경 구축 때 `install` |
| 기록 주체 | 시연에서 실행한 `monitor_demo` | cron이 매분 실행하는 `monitor.sh` |
| 수명 | 시연 후 삭제 | 계속 누적, logrotate가 관리 |

**④ 결과와 해석**

`less`·`tail` · 결과 종류: **실제 동작 확인** (값은 예시)

```text
[2026-11-18 18:18:02] PID:N/A CPU:0.1% MEM:2.9% DISK_USED:0.2%
[2026-11-18 18:19:02] PID:180047 CPU:0.2% MEM:3.1% DISK_USED:0.2%
[2026-11-18 18:20:02] PID:180047 CPU:0.2% MEM:3.1% DISK_USED:0.2%
```

| 필드 | 의미 |
|---|---|
| `[날짜 시각]` | 점검 시각 |
| `PID:180047` | 이번 점검에서 확인된 Agent PID. Agent PID 중 15034 소켓을 가진 PID를 우선 기록하고, 그런 PID를 확인할 수 없으면 찾은 Agent PID 중 첫 번째를 기록 |
| `PID:N/A` | 이번 점검에서 **Agent 프로세스를 확인하지 못해** 기록할 PID가 없음(N/A = Not Available). 값을 지어내지 않음 |
| `CPU` / `MEM` / `DISK_USED` | 점검 시점의 서버 전체 사용률 |

위 예시에서는 첫 줄과 둘째 줄 사이에 Agent가 실행되어 PID가 나타나고 메모리 사용률이 달라졌습니다. 자원 값은 시스템 전체 기준이므로 변화가 모두 Agent 때문이라고 단정하지는 않습니다. `less`로 앞부분을 보면 공식 형식을 도입하기 전의 상세 형식 줄이 있을 수 있습니다([README §7](../README.md#7-구현-범위와-한계)).

*`PID:N/A`의 정확한 의미* · `monitor.sh`는 프로세스 점검이 `OK`일 때만 PID를 기록합니다. 그래서 `N/A`는 다음 중 하나입니다.

| 경우 | 화면의 프로세스 점검 |
|---|---|
| 패턴과 일치하는 Agent 프로세스가 없음(Agent를 실행하지 않은 평소 상태) | `[FAIL] PROCESS` |
| 프로세스 식별 패턴(`AGENT_PROCESS_PATTERN`)이 설정되지 않음 | `[PENDING] PROCESS` |
| `pgrep` 실행 자체가 실패 | `[ERROR] PROCESS` |

반대로 Agent 프로세스는 있지만 15034를 LISTEN하지 않으면 PID는 기록되고 판정만 UNHEALTHY가 됩니다. 즉 `PID:N/A`는 "포트 장애"가 아니라 "Agent 프로세스를 확인하지 못함"을 뜻하며, 어느 경우인지는 같은 실행의 화면 출력으로 구분합니다.

`wc -l`·`ls -lh` · 결과 종류: **실제 동작 확인** (값은 예시)

```text
2760 /var/log/agent-app/monitor.log
-rw-rw---- 1 agent-admin agent-core 180K Nov 18 18:20 /var/log/agent-app/monitor.log
```

| 부분 | 의미 |
|---|---|
| `2760` | 누적된 줄 수 |
| `-rw-rw----` | 운영 계정(소유자)과 agent-core 그룹은 읽기·쓰기, 그 밖의 사용자는 접근 불가. 숫자로는 `660`. 끝에 `+`가 붙으면 ACL이 함께 적용된 파일 |
| `180K` | 파일 크기. 순환 기준인 9 MiB에 얼마나 가까운지 확인([STEP 11](#step-11-logrotate)) |
| `Nov 18 18:20` | 마지막 기록 시각 |

> **구성 참고** · `install -o agent-admin -g agent-core -m 0660 /dev/null /var/log/agent-app/monitor.log` — 빈 입력(`/dev/null`)을 복사해 지정한 속성의 빈 파일을 만듭니다.

**⑤ 설명 포인트**

- 점검 한 번에 한 줄만 추가되므로 시간에 따른 Agent 유무와 자원 사용률의 변화를 읽을 수 있습니다.
- `PID:N/A`는 그 점검에서 Agent 프로세스를 확인하지 못했다는 기록입니다.
- 수동 시연 기록(임시 로그)과 운영 기록(`monitor.log`)을 분리해 운영 로그를 오염시키지 않습니다.

[↑ 실습 STEP 9](peer-review.md#step-9-로그-기록)

## STEP 10. Cron

> [실습 STEP 10으로 돌아가기](peer-review.md#step-10-cron) · [미션 스토리 11/13][scene11]

**① 목적** · cron 서비스가 켜져 있고 `monitor.sh` 예약 작업이 등록되어 있는지 확인하고, 이미 쌓인 운영 로그의 시각 간격으로 매분 실행을 확인합니다.

**② 실행 명령**

```bash
B systemctl is-active cron
B crontab -u agent-admin -l
B tail -n 10 "$MONITOR_LOG"
# 기록이 부족하거나 추가 시연이 필요할 때 (종료: Ctrl+C)
orb -m "$MACHINE" sudo tail -f "$MONITOR_LOG"
```

**③ 구성 요소**

| 명령 | 구분 | 의미 |
|---|---|---|
| `systemctl is-active cron` | 명령어 + 하위 명령 + 인자 | 서비스 `cron`이 지금 실행 중인지 한 단어로 출력 |
| `crontab` | 명령어 | 사용자별 예약 작업 목록 관리 |
| `-u agent-admin` | 옵션 + 값 | 대상 계정(다른 계정 지정은 root만 가능) |
| `-l` | 옵션 | 목록 출력(list). 내용을 바꾸지 않음 |
| `tail -n 10` | 명령어 + 옵션 | 파일의 마지막 10줄 출력 |
| `tail -f` | 명령어 + 옵션 | 마지막 10줄을 출력한 뒤 끝나지 않고, 추가되는 줄을 계속 출력(follow). `Ctrl+C`로 종료 |

`tail -f`는 키보드로 종료하는 명령이므로 [STEP 9](#step-9-로그-기록)의 `less`처럼 `B` 대신 `orb -m "$MACHINE" sudo`로 실행합니다. `Ctrl+C`는 `tail`만 끝내며 cron과 로그에는 영향을 주지 않습니다.

**④ 결과와 해석**

1~2줄 · 결과 종류: **설정 조회**

```text
active
# … (설명 주석 줄)
# BEGIN B4-1 monitor (managed by scripts/monitor-cron.sh; do not edit inside)
* * * * * MONITOR_TRIGGER=cron /opt/agent-app/bin/monitor.sh >/dev/null 2>&1
# END B4-1 monitor
```

*별표 다섯 개의 의미*

| 자리 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 항목 | 분 | 시 | 일 | 월 | 요일 |
| `*` | 매분 | 매시 | 매일 | 매월 | 모든 요일 |

다섯 자리가 모두 `*`이므로 **매분** 실행합니다. 예를 들어 `0 3 * * *`은 매일 3시 0분입니다.

| 작업 줄의 나머지 | 의미 |
|---|---|
| `MONITOR_TRIGGER=cron` | 이 실행에만 적용되는 환경변수. 누가 실행했는지 표시 |
| `/opt/agent-app/bin/monitor.sh` | 실행할 스크립트(절대 경로) |
| `>/dev/null 2>&1` | 화면 출력(표준 출력·표준 오류)을 버림. 기록은 `monitor.sh`가 로그 파일에 직접 남깁니다 |

3줄 · 결과 종류: **실제 동작 확인** (값은 예시, 마지막 3줄만 표시)

```text
[2026-11-18 18:18:02] PID:… CPU:…% MEM:…% DISK_USED:…%
[2026-11-18 18:19:02] PID:… CPU:…% MEM:…% DISK_USED:…%
[2026-11-18 18:20:02] PID:… CPU:…% MEM:…% DISK_USED:…%
```

기록 시각이 약 1분 간격입니다. 시연의 수동 점검은 임시 로그에만 기록하므로, 운영 로그에 매분 쌓인 줄은 cron이 실행한 결과입니다. Mac이나 Machine이 꺼져 있던 동안에는 기록이 없어 간격이 벌어질 수 있습니다.

줄 수와 inode를 70초 전후로 비교하는 엄격한 검증은 [상세 실습 안내서 6단계](peer-review-details.md#6-cron과-로그-관리)에 있습니다.

> **구성 참고** · `bash scripts/monitor-cron.sh install` — Machine 안에서 agent-admin의 crontab에 위 관리 블록을 등록합니다. 기존 다른 예약 작업은 유지합니다.

**⑤ 설명 포인트**

- `crontab -l`은 "등록되어 있다"(설정), 약 1분 간격으로 쌓인 기록은 "실제로 실행됐다"(동작)를 보여 줍니다.
- cron은 Agent와 별개의 서비스입니다. Agent가 종료되어도 점검은 계속되고 `PID:N/A`가 기록됩니다.

[↑ 실습 STEP 10](peer-review.md#step-10-cron)

## STEP 11. Logrotate

> [실습 STEP 11로 돌아가기](peer-review.md#step-11-logrotate) · [미션 스토리 12/13][scene12]

**① 목적** · 로그 순환 정책이 `monitor.log`에 적용되는지와 정책을 실행하는 일정(타이머)을 확인하고, 테스트 로그로 실제 순환 과정을 확인합니다.

**② 실행 명령**

```bash
B logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|considering log|needs? rotating'
B systemctl list-timers logrotate.timer --no-pager
./scripts/demo-logrotate.sh --machine "$MACHINE"
```

**③ 구성 요소**

*1줄의 처리 순서*

1. `B logrotate -d /etc/logrotate.d/agent-app` — Machine 안에서 정책을 **시험 실행**합니다.
2. `2>&1` — 표준 오류(2번 통로)를 표준 출력(1번 통로)과 같은 곳으로 보냅니다.
3. `|` — 합쳐진 출력을 Mac의 `grep`에 넘깁니다.
4. `grep -E '…'` — 판정에 필요한 줄만 고릅니다.

| 요소 | 구분 | 의미 |
|---|---|---|
| `logrotate` | 명령어 | 로그 파일 순환 도구 |
| `-d` | 옵션 | 디버그(시험) 모드. 판단 과정을 출력할 뿐 **파일을 바꾸지 않음** |
| `/etc/logrotate.d/agent-app` | 인자 | 시험할 정책 파일 |
| `2>&1` | 재지정 | `logrotate -d`는 판단 과정을 표준 오류로 출력합니다. 파이프는 표준 출력만 전달하므로 둘을 합쳐야 `grep`이 볼 수 있습니다 |
| `needs? rotating` | 패턴 | `s?`는 "s가 있어도 없어도 됨". `needs rotating`과 `does not need rotating`을 모두 찾습니다 |

출력의 두 통로: 프로그램은 일반 결과를 **표준 출력(1)**, 오류·진단 메시지를 **표준 오류(2)**로 내보냅니다. 화면에서는 둘 다 보이지만, `|`로는 1번만 넘어갑니다.

*2줄*

| 요소 | 구분 | 의미 |
|---|---|---|
| `systemctl list-timers` | 명령어 + 하위 명령 | systemd 타이머(예약 실행)의 다음·직전 실행 시각 출력 |
| `logrotate.timer` | 인자 | 조회할 타이머 |
| `--no-pager` | 옵션 | 페이지 넘김 화면(`less`) 없이 바로 출력 |

*정책 파일 `/etc/logrotate.d/agent-app`의 주요 설정*

| 설정 | 의미 |
|---|---|
| `size 9M` | 검사할 때 크기가 9 MiB(9 × 1024 × 1024 = 9,437,184 bytes) 이상이면 순환 |
| `rotate 9` | 지난 로그를 9개(`monitor.log.1` ~ `.9`)까지 보관. 활성 로그를 포함해 최대 10개 |
| `create 0660 agent-admin agent-core` | 순환 후 같은 권한의 새 빈 로그 생성 |
| `su agent-admin agent-core` | 순환 작업을 root 대신 이 계정·그룹으로 수행 |
| `missingok` / `notifempty` / `nocompress` | 파일이 없어도 오류 아님 / 빈 파일은 순환 안 함 / 압축 안 함 |

*3줄 — `demo-logrotate.sh`의 처리 순서*

1. Machine 안에서 `agent-admin` 계정으로 실행합니다. 운영 정책의 `su agent-admin agent-core`와 같은 계정입니다.
2. `mktemp -d`로 임시 디렉터리 `/tmp/b4-logrotate-demo.(6글자)`를 만들고, 그 안에 테스트 로그·전용 설정·상태 파일을 둡니다.
3. 1KiB를 넘는 테스트 로그를 쓰고 아래 명령으로 실제 순환을 실행합니다. 이를 10회 반복하며 1회차와 10회차의 전후 목록을 출력합니다.
4. 결과가 예상과 다르면 `[FAIL]`로 끝납니다. 성공·실패와 관계없이 임시 디렉터리를 삭제합니다.

```text
logrotate -s (임시 디렉터리)/logrotate.state (임시 디렉터리)/logrotate.conf
```

| 요소 | 의미 |
|---|---|
| `-s 파일` | 마지막 순환 시각을 적는 **상태 파일**을 따로 지정. 생략하면 운영용 `/var/lib/logrotate/status`를 사용 |
| `-d` 없음 | 시험 모드가 아니므로 파일 이름을 실제로 바꾸고 삭제 |
| 설정 파일 인자 | 이 파일에 적힌 테스트 로그만 처리. `/etc/logrotate.d/`의 운영 설정은 읽지 않음 |

| 설정 | 운영 | 시연 |
|---|---|---|
| 대상 | `/var/log/agent-app/monitor.log` | 임시 디렉터리의 `monitor.log` |
| 순환 기준 | `size 9M` | `size 1k`(1,024 bytes) |
| 보관 개수 | `rotate 9` | `rotate 9` |
| 실행 | `logrotate.timer`가 하루 한 번 | 스크립트가 즉시 10회 |

**④ 결과와 해석**

1줄 · 결과 종류: **설정 조회**(시험 실행 판단 결과, 형식 예시)

```text
rotating pattern: /var/log/agent-app/monitor.log  9437184 bytes (9 rotations)
considering log /var/log/agent-app/monitor.log
  log does not need rotating (log size is below the 'size' threshold)
```

| 줄 | 해석 |
|---|---|
| `9437184 bytes (9 rotations)` | `size 9M`, `rotate 9`가 그대로 적용됨 |
| `considering log …monitor.log` | 운영 로그가 정책 대상에 포함됨 |
| `does not need rotating` | 아직 9 MiB 미만이라 지금은 순환할 필요가 없음(정상) |

2줄 · 결과 종류: **설정 조회** (값은 예시)

```text
NEXT                        LEFT     LAST                        PASSED   UNIT            ACTIVATES
Thu 2026-12-17 00:00:00 KST 9h left  Wed 2026-12-16 00:00:02 KST 14h ago  logrotate.timer logrotate.service

1 timers listed.
```

| 열 | 의미 |
|---|---|
| `NEXT` / `LEFT` | 다음 검사 시각 / 남은 시간 |
| `LAST` / `PASSED` | 직전 검사 시각 / 지난 시간 |
| `ACTIVATES` | 타이머가 실행할 서비스 |

3줄 · 결과 종류: **실제 동작 확인** (10회차 부분, 가운데 줄 생략)

```text
== 2~9회차 순환을 반복한 뒤, 10회차 순환 전 ==
  monitor.log      1320 bytes  ROUND-10
  monitor.log.1    1320 bytes  ROUND-09
  …
  monitor.log.9    1320 bytes  ROUND-01
== 10회차 순환 후: 가장 오래된 ROUND-01 삭제 ==
  monitor.log         0 bytes  (빈 파일)
  monitor.log.1    1320 bytes  ROUND-10
  …
  monitor.log.9    1320 bytes  ROUND-02

[ OK ] 활성 로그 1개 + 보관 로그 9개 = 10개 유지, ROUND-01 삭제 확인
[ OK ] 임시 파일 정리 완료: /tmp/b4-logrotate-demo.(6글자)
```

| 부분 | 해석 |
|---|---|
| `ROUND-NN` | 파일 첫 줄에 적힌 회차. 파일 이름이 바뀌어도 어느 로그인지 추적할 수 있음 |
| `.1` → `.2` → … → `.9` | 순환할 때마다 번호가 한 칸씩 밀림. 번호가 클수록 오래된 로그 |
| `ROUND-01` 사라짐 | `.9`보다 뒤로 밀린 로그는 `rotate 9`에 따라 삭제 |
| `monitor.log` 0 bytes | `create`가 만든 새 활성 로그. 다음 기록부터 여기에 쌓임 |

*로그 순환 정책과 검증 결과의 구분*

- 1~2줄은 **운영 정책과 일정이 올바르게 설정되어 있음**을, 3줄은 **logrotate가 실제로 파일을 순환하고 삭제하는 과정**을 보여 줍니다. 3줄의 대상은 테스트 로그입니다.
- 운영 로그는 아직 9 MiB에 도달하지 않아 실제 순환은 일어나지 않았고, 시연에서도 강제 순환은 하지 않습니다. 운영 크기 기준의 순환과 최대 10개 보관은 별도 테스트 Machine에서 검증했습니다([README §4.4](../README.md#44-로그-순환-정책)).
- 크기는 하루 한 번 검사할 때만 확인하므로, 검사 사이에 9 MiB를 조금 넘을 수 있습니다(엄격한 최대 크기 제한이 아님).

> **구성 참고** · `systemctl enable --now logrotate.timer` — 타이머를 부팅 시 자동 시작으로 등록하고 지금 켭니다([STEP 1](#step-1-ssh-원격-접속)의 `enable --now`와 같음).

**⑤ 설명 포인트**

- `-d`는 파일을 바꾸지 않는 시험 모드라서 운영 로그를 건드리지 않고 정책을 확인할 수 있습니다.
- `2>&1`이 없으면 `-d`의 출력이 `grep`을 거치지 않고 화면에 그대로 나옵니다.
- `size 9M` + `rotate 9` = 9 MiB마다 순환, 활성 로그 포함 최대 10개 보관입니다.
- 시연 스크립트는 대상 로그·설정·상태 파일을 모두 따로 두어 운영 환경을 바꾸지 않고 실제 순환을 보여 줍니다.

[↑ 실습 STEP 11](peer-review.md#step-11-logrotate)

## 전체 정리

> [실습 전체 정리로 돌아가기](peer-review.md#전체-정리) · [미션 스토리 13/13][scene13]

**① 목적** · 시연용 Agent를 종료해 장애 판정을 확인하고, STEP 7에서 만든 시연용 임시 로그를 안전하게 삭제합니다.

**② 실행 명령**

```bash
# 이번 시연에서 직접 시작한 Agent 종료 후 같은 점검 실행
./scripts/demo-agent.sh --machine "$MACHINE" stop "${DEMO_RUN:?}" && monitor_demo
# 시연용 로그 삭제
[[ "${DEMO_LOG:-}" == /tmp/b4-peer-monitor.?????? ]] &&
  B runuser -u agent-admin -- rm -- "$DEMO_LOG" && unset DEMO_LOG
```

**③ 구성 요소**

*Agent 종료 명령의 처리 순서*

1. `"${DEMO_RUN:?}"` — 터미널 2에 붙여 넣은 `PID:UUID` 값. 비어 있으면 실행하지 않습니다(STEP 7의 `:?`와 같은 안전장치).
2. `demo-agent.sh … stop` — 아래 확인을 모두 통과한 경우에만 종료 신호를 보냅니다.
   - 값의 형식이 `숫자:UUID`인가
   - 그 PID의 실행 파일이 제공 Agent인가(`/proc/PID/exe`)
   - 그 프로세스의 환경변수에 시연 식별자(`B4_DEMO_ID`)가 있는가
   - 그 PID의 프로세스 그룹 번호(PGID)와 세션 번호(SID)가 모두 자기 PID와 같은가(`setsid`로 시작한 리더인가)
3. 통과하면 `kill -INT -- -PID`로 **그 프로세스 그룹**(부모·자식 Agent)에 중단 신호를 보내고, 약 0.2초 간격으로 최대 약 6초 동안 그룹에 남은 프로세스가 없는지 확인합니다.
4. `&&` — 종료가 확인된 경우에만 `monitor_demo`로 같은 점검을 다시 실행합니다.

*종료 신호*

| 신호 | 의미 | 사용 |
|---|---|---|
| `SIGINT` (`-INT`) | 중단 요청. 키보드 Ctrl+C와 같은 신호 | `stop`이 보내는 신호 |
| `SIGTERM` (`-TERM`) | 정상 종료 요청. `kill`의 기본 신호 | 이번 시연에서는 사용하지 않음 |
| `SIGKILL` (`-KILL`) | 강제 종료. 프로그램이 거부할 수 없음 | 사용하지 않음 |
| `-0` | 신호를 보내지 않고 프로세스 존재 여부만 확인 | 종료 확인 반복에 사용 |

`kill`의 대상 앞에 `-`를 붙인 `-PID`는 "그 번호의 **프로세스 그룹** 전체"를 뜻합니다. 그 앞의 `--`는 `-PID`를 옵션으로 오해하지 않게 합니다. `kill -0 -- -PID`도 같은 방식으로 그룹 안에 살아 있는 프로세스가 있는지만 확인합니다.

*세션과 프로세스 그룹*

| 구분 | 프로세스 그룹 | 세션 |
|---|---|---|
| 뜻 | 신호를 함께 받는 프로세스 묶음 | 프로세스 그룹 여러 개를 담는 더 큰 묶음(보통 터미널 하나에 대응) |
| 번호 | PGID = 그룹 리더의 PID | SID = 세션 리더의 PID |
| 이 시연에서 | `setsid`가 세션과 함께 만든 새 그룹. Agent가 그룹 리더라 PGID = Agent PID | `setsid`가 새로 만든 세션. Agent가 세션 리더라 SID = Agent PID |
| `kill`과의 관계 | `kill -- -PGID`의 대상 | `kill`로 세션 전체를 직접 지정하는 방법은 없음 |

Agent가 만든 자식 프로세스는 스스로 그룹을 바꾸지 않는 한 부모의 프로세스 그룹에 남으므로, 그룹에 보낸 신호를 함께 받습니다. `stop`이 SID까지 확인하는 이유는 이 그룹이 `setsid`로 새로 만든 시연용 묶음인지 검증하기 위해서입니다. 신호의 대상은 세션이 아니라 프로세스 그룹입니다.

*로그 삭제 명령의 처리 순서*

| 순서 | 요소 | 의미 |
|---|---|---|
| 1 | `[[ … ]]` | 조건 검사. 참이면 종료 코드 0 |
| 1 | `"${DEMO_LOG:-}"` | 변수가 없으면 빈 글자로 취급(`:?`와 달리 멈추지 않고 검사를 거짓으로 만듦) |
| 1 | `== /tmp/b4-peer-monitor.??????` | 따옴표 없는 오른쪽은 **패턴**. `?` 하나는 아무 글자 1개이므로, `mktemp`가 만든 형식과 정확히 같은 경로만 참 |
| 2 | 줄 끝의 `&&` | 검사가 참일 때만 다음 줄을 실행 |
| 3 | `runuser -u agent-admin --` | root가 아닌 **임시 파일 소유 계정**으로 삭제. 아래 *`/tmp`의 sticky bit와 삭제 권한* 참고 |
| 3 | `rm -- "$DEMO_LOG"` | 파일 삭제. `--`는 경로가 `-`로 시작해도 옵션으로 해석하지 않게 함 |
| 4 | `&& unset DEMO_LOG` | 삭제에 성공하면 변수를 지워 같은 명령의 재사용을 막음 |

*안전장치 요약*

| 장치 | 막는 사고 |
|---|---|
| 경로 패턴 검사 | 변수가 비었거나 다른 경로(예: 운영 로그)를 가리킬 때 삭제 |
| 운영 계정으로 삭제 | root 권한으로 엉뚱한 파일 삭제 |
| `rm --` | 이상한 파일 이름이 옵션으로 해석됨 |
| `unset` | 이미 지운 경로로 다시 실행 |

*`/tmp`의 sticky bit와 삭제 권한*

파일 삭제는 파일 내용이 아니라 **디렉터리의 목록을 바꾸는 작업**입니다. 그래서 원래는 파일 자신의 권한이 아니라 디렉터리의 쓰기·진입 권한(`w`, `x`)으로 결정됩니다.

| 항목 | 내용 |
|---|---|
| `/tmp` 권한 | `1777` (`drwxrwxrwt`). 모든 사용자가 쓰기 가능하고, 맨 앞 `1`(끝자리 `t`)이 **sticky bit** |
| sticky bit가 없다면 | 디렉터리에 쓰기 권한이 있는 누구나 다른 사람의 파일도 지우거나 이름을 바꿀 수 있음 |
| sticky bit가 있으면 | 삭제·이름 변경은 **파일 소유자, 디렉터리 소유자(`/tmp`는 root), root**만 가능 |
| 이 명령에서 | `DEMO_LOG`는 agent-admin이 `mktemp`로 만든 파일이라 agent-admin이 지울 수 있음. 다른 계정 소유의 `/tmp` 파일은 `Operation not permitted`로 거부됨 |

이 보호는 root에게는 적용되지 않으므로 root가 아닌 agent-admin으로 삭제합니다. 다만 sticky bit는 agent-admin **자신의** 다른 `/tmp` 파일까지 막지는 못합니다. 그래서 어떤 파일을 지울지는 경로 패턴 검사가 먼저 제한하고, sticky bit와 운영 계정 실행은 그 검사가 놓친 경우의 피해 범위를 줄이는 역할입니다.

**④ 결과와 해석** · 결과 종류: **실제 동작 확인**

Agent 종료와 점검 (주요 줄만 표시)

```text
[ OK ] 시연용 Agent 종료: (PID)
(시각) [FAIL] PROCESS no process matches pattern '^/opt/agent-app/bin/agent-app-linux-x86'
(시각) [FAIL] PORT tcp/15034 not LISTEN
(시각) [INFO] SUMMARY result=UNHEALTHY exit=1 fail=2 …
MONITOR_EXIT=1
```

프로세스와 포트 점검이 모두 실패해 `fail=2`, 종료 코드 1입니다. 실습 실패가 아니라 장애 감지 시험의 기대 결과입니다. 판정 기준은 [STEP 8](#step-8-장애와-경고-판정)의 표와 같습니다.

cron은 Agent와 별개의 서비스이므로 계속 실행됩니다. Agent 종료 후 다음 점검부터 운영 로그에 `PID:N/A`가 기록됩니다.

로그 삭제는 성공하면 아무것도 출력하지 않습니다. 조건이 맞지 않으면 삭제 명령 자체가 실행되지 않습니다. 확인하려면 `echo "${DEMO_LOG:-삭제됨}"`으로 변수가 비었는지 볼 수 있습니다.

**⑤ 설명 포인트**

- `stop`은 여러 조건을 확인한 뒤 시연용으로 띄운 Agent의 프로세스 그룹에만 신호를 보내므로 다른 프로세스를 잘못 끄지 않습니다.
- STEP 8의 경고는 종료 코드 0, 여기의 장애는 종료 코드 1입니다.
- 삭제 명령은 실수의 대가가 크므로, 대상 경로·실행 계정·옵션 해석을 각각 제한했습니다.
- 운영 로그(`monitor.log`)는 이 명령의 패턴과 맞지 않으므로 절대 삭제되지 않습니다.

[↑ 실습 전체 정리](peer-review.md#전체-정리)

[story]: https://hyun02063185-ax-beginner.github.io/codyssey-mission-tech-glossary/#/missions/main-M07/story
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
