#!/bin/bash
# Start and stop a single B4-1 demonstration run from the Mac.
set -u

usage() {
  printf '%s\n' '사용법: ./scripts/demo-agent.sh [--machine NAME] start | status | stop DEMO_RUN'
}

fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

machine=b4-lab
if [ "${1:-}" = --machine ]; then
  [ -n "${2:-}" ] || fail '--machine에 Machine 이름을 지정하세요.'
  machine=$2
  shift 2
fi
[[ "$machine" =~ ^[a-z0-9][a-z0-9-]*$ ]] || fail "유효하지 않은 Machine 이름: $machine"
action=${1:-}
if [ "$#" -gt 0 ]; then shift; fi
case "$action:$#" in
  start:0|status:0|stop:1) ;;
  -h:0|--help:0) usage; exit 0;;
  *) usage >&2; exit 2;;
esac

if ! command -v orb >/dev/null 2>&1; then
  export PATH="$HOME/.orbstack/bin:$PATH"
fi
command -v orb >/dev/null 2>&1 || fail 'orb CLI를 찾을 수 없습니다. OrbStack 설치 및 실행 상태를 확인하세요.'

orb -m "$machine" sudo bash -s -- "$action" "${1:-}" <<'BASH'
set -u

agent=/opt/agent-app/bin/agent-app-linux-x86
agent_pattern='^([^[:space:]]*/)?agent-app-linux-x86([[:space:]]|$)'
fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

agent_processes() {
  local rc=0
  pgrep -af -- "$agent_pattern" || rc=$?
  if [ "$rc" -eq 1 ]; then
    # Linux comm also identifies the binary when argv[0] was changed.
    rc=0
    pgrep -ax -- 'agent-app-linux' || rc=$?
  fi
  [ "$rc" -le 1 ] || fail 'Agent 프로세스를 조회하지 못했습니다.'
}

case "$1" in
  start|status)
    processes=$(agent_processes) || exit 1
    sockets=$(ss -Hltnp 'sport = :15034') || fail 'TCP 15034의 LISTEN 상태를 조회하지 못했습니다.'
    if [ "$1" = status ]; then
      printf 'Agent 프로세스\n%s\nTCP 15034\n%s\n' "${processes:-없음}" "${sockets:-LISTEN 없음}"
      exit 0
    fi
    if [ -n "$processes" ] || [ -n "$sockets" ]; then
      printf '%s\n' "$processes" "$sockets" >&2
      fail '기존 Agent 또는 TCP 15034 리스너가 있어 시연용 Agent 기동을 중단합니다.'
    fi
    exec runuser -u agent-admin -- env -i --default-signal=INT PATH=/usr/bin:/bin HOME=/home/agent-admin \
      setsid --fork --wait bash -c '
        cd "$HOME" || exit 1
        set -a
        . /etc/default/agent-app || exit 1
        set +a
        B4_DEMO_ID=$(cat /proc/sys/kernel/random/uuid) || exit 1
        export B4_DEMO_ID
        printf "DEMO_RUN=%s:%s\n" "$$" "$B4_DEMO_ID"
        exec "$1"
      ' _ "$agent"
    ;;
  stop)
    receipt=$2
    [[ "$receipt" =~ ^[1-9][0-9]*:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]] ||
      fail 'start가 출력한 DEMO_RUN 값을 지정하세요.'
    exec runuser -u agent-admin -- bash -c '
      fail() { printf "[FAIL] %s\n" "$*" >&2; exit 1; }
      pid=$1 id=$2 agent=$3
      [[ $(readlink "/proc/$pid/exe") == "$agent" ]] &&
        grep -zqxF "B4_DEMO_ID=$id" "/proc/$pid/environ" 2>/dev/null &&
        read -r pgid sid < <(ps -p "$pid" -o pgid=,sid=) &&
        [[ $pgid == "$pid" && $sid == "$pid" ]] ||
        fail "시연용 Agent 세션을 확인할 수 없습니다."
      kill -INT -- "-$pid" || fail "시연용 Agent에 종료 요청을 보내지 못했습니다."
      for ((attempt=0; attempt<30; attempt++)); do
        if ! kill -0 -- "-$pid" 2>/dev/null; then
          printf "[ OK ] 시연용 Agent 종료: %s\n" "$pid"
          exit 0
        fi
        sleep 0.2
      done
      fail "시연용 Agent 종료를 확인하지 못했습니다. status로 상태를 확인하세요."
    ' _ "${receipt%%:*}" "${receipt#*:}" "$agent"
    ;;
esac
BASH
