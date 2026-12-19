#!/bin/bash
# Demonstrate a real logrotate run on throwaway logs inside the Machine.
# The operational log, policy, timer and logrotate state file are never used.
set -u

usage() {
  printf '%s\n' '사용법: ./scripts/demo-logrotate.sh [--machine NAME]'
}

fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

machine=b4-lab
while [ "$#" -gt 0 ]; do
  case "$1" in
    --machine)
      [ -n "${2:-}" ] || fail '--machine에 Machine 이름을 지정하세요.'
      machine=$2
      shift 2;;
    -h|--help) usage; exit 0;;
    *) usage >&2; exit 2;;
  esac
done
[[ "$machine" =~ ^[a-z0-9][a-z0-9-]*$ ]] || fail "유효하지 않은 Machine 이름: $machine"

if ! command -v orb >/dev/null 2>&1; then
  export PATH="$HOME/.orbstack/bin:$PATH"
fi
command -v orb >/dev/null 2>&1 || fail 'orb CLI를 찾을 수 없습니다. OrbStack 설치 및 실행 상태를 확인하세요.'

# Run as agent-admin, the same account the operational policy rotates with ("su agent-admin agent-core").
orb -m "$machine" sudo runuser -u agent-admin -- bash -s <<'BASH'
set -u
export LC_ALL=C PATH=/usr/sbin:/usr/bin:/sbin:/bin
umask 077

fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }
command -v logrotate >/dev/null 2>&1 || fail 'logrotate 명령을 찾을 수 없습니다.'

cd / || exit 1
dir=$(mktemp -d /tmp/b4-logrotate-demo.XXXXXX) || fail '임시 디렉터리를 만들지 못했습니다.'
cleanup() {
  # Only the directory created above can match this pattern.
  [[ "$dir" == /tmp/b4-logrotate-demo.?????? ]] && [ ! -L "$dir" ] && rm -rf -- "$dir" ||
    { printf '[FAIL] 임시 디렉터리를 정리하지 못했습니다: %s\n' "$dir" >&2; return 1; }
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM PIPE

log=$dir/monitor.log
conf=$dir/logrotate.conf
state=$dir/logrotate.state

cat > "$conf" <<CONF || fail '시연용 설정 파일을 만들지 못했습니다.'
$log {
    size 1k
    rotate 9
    create 0660 agent-admin agent-core
    missingok
    notifempty
    nocompress
}
CONF

write_log() { # round number -> 40 lines x 33 bytes = 1320 bytes, over the 1 KiB threshold
  local i
  for ((i=1; i<=40; i++)); do
    printf 'ROUND-%02d line-%02d rotation-demo..\n' "$1" "$i"
  done >> "$log" || fail '테스트 로그를 쓰지 못했습니다.'
}

rotate() { logrotate -s "$state" "$conf" || fail 'logrotate 실행에 실패했습니다.'; }

round_of() { local line=; read -r line < "$1"; line=${line%% *}; printf '%s' "${line:-(빈 파일)}"; }

list_logs() {
  local n f
  for n in '' .1 .2 .3 .4 .5 .6 .7 .8 .9 .10; do
    f=$log$n
    [ -e "$f" ] || continue
    printf '  %-15s %5s bytes  %s\n' "${f##*/}" "$(stat -c %s -- "$f")" "$(round_of "$f")"
  done
}

printf '== 시연용 설정 (운영 설정과 별도) ==\n'
cat -- "$conf"

write_log 1
printf '\n== 1회차 순환 전 ==\n'; list_logs
rotate
printf '== 1회차 순환 후: monitor.log -> monitor.log.1, 새 monitor.log 생성 ==\n'; list_logs
[ "$(round_of "$log.1")" = ROUND-01 ] && [ -e "$log" ] && [ ! -s "$log" ] ||
  fail '1회차 순환 결과가 예상과 다릅니다.'

for ((round=2; round<=9; round++)); do write_log "$round"; rotate; done
write_log 10
printf '\n== 2~9회차 순환을 반복한 뒤, 10회차 순환 전 ==\n'; list_logs
[ "$(round_of "$log.9")" = ROUND-01 ] || fail '보관 로그 9개가 예상과 다릅니다.'
rotate
printf '== 10회차 순환 후: 가장 오래된 ROUND-01 삭제 ==\n'; list_logs

logs=("$log"*)
[ "${#logs[@]}" -eq 10 ] && [ ! -e "$log.10" ] && [ "$(round_of "$log.1")" = ROUND-10 ] &&
  [ "$(round_of "$log.9")" = ROUND-02 ] && ! grep -q '^ROUND-01 ' "${logs[@]}" ||
  fail '10회차 순환 결과가 예상과 다릅니다.'
printf '\n[ OK ] 활성 로그 1개 + 보관 로그 9개 = 10개 유지, ROUND-01 삭제 확인\n'

trap - EXIT
cleanup || exit 1
printf '[ OK ] 임시 파일 정리 완료: %s\n' "$dir"
BASH
