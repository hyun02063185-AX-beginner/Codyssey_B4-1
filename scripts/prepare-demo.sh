#!/bin/bash
# Prepare the B4-1 practice environment from the Mac.
set -u

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd) || exit 1
BOOTSTRAP="$SCRIPT_DIR/bootstrap-orbstack.sh"
MACHINE=b4-lab
AGENT_SRC="$HOME/Downloads/agent-app/agent-app-linux-x86"
AGENT_DEST=/opt/agent-app/bin/agent-app-linux-x86
# docs/b4-1-agent-runtime.md, 제공 파일 확인
AGENT_SHA=cdbae8c066e734916b7cd25dc9e651818acf63b2e6817125ede5e85a4de0ff5a
REPAIR=0

usage() {
  cat <<'EOF'
사용법: ./scripts/prepare-demo.sh [--agent-source FILE] [--machine NAME] [--repair]
  --agent-source FILE  제공 Agent 원본 (기본값: ~/Downloads/agent-app/agent-app-linux-x86)
  --machine NAME       OrbStack Machine (기본값: b4-lab)
  --repair             점검에서 확인한 기존 Machine의 설정 차이를 복구
EOF
}

fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --agent-source|--machine)
      [ -n "${2:-}" ] || fail "$1 옵션에 값을 지정하세요. (--help)"
      case "$1" in
        --agent-source) AGENT_SRC="$2";;
        --machine) MACHINE="$2";;
      esac
      shift 2;;
    --repair) REPAIR=1; shift;;
    -h|--help) usage; exit 0;;
    *) fail "알 수 없는 옵션: $1 (--help)";;
  esac
done
[[ "$MACHINE" =~ ^[a-z0-9][a-z0-9-]*$ ]] || fail "유효하지 않은 Machine 이름: $MACHINE"

if ! command -v orb >/dev/null 2>&1; then
  export PATH="$HOME/.orbstack/bin:$PATH"
fi
command -v orb >/dev/null 2>&1 || fail "orb CLI를 찾을 수 없습니다. OrbStack 설치 및 실행 상태를 확인하세요."
machines=$(orb list --quiet) || fail "OrbStack이 Machine 목록을 반환하지 못했습니다. OrbStack 실행 상태를 확인하세요."
printf '[ OK ] OrbStack 응답 및 Machine 목록 확인\n'

[ -f "$AGENT_SRC" ] && [ -r "$AGENT_SRC" ] || fail "Agent 원본을 읽을 수 없습니다: $AGENT_SRC. 압축 해제 위치를 확인하거나 --agent-source를 지정하세요."
source_sha=$(shasum -a 256 < "$AGENT_SRC") || fail "Agent 원본의 SHA-256을 읽지 못했습니다: $AGENT_SRC"
source_sha=${source_sha%% *}
[ "$source_sha" = "$AGENT_SHA" ] || fail "Agent 원본 SHA-256 불일치: $AGENT_SRC (예상: $AGENT_SHA, 실제: $source_sha)"
printf '[ OK ] Agent 원본 SHA-256 확인\n'

# A repair is permitted only after a completed bootstrap check reports drift.
environment_check() {
  local output rc=0 summary
  output=$("$BOOTSTRAP" --machine "$MACHINE" check --no-run) || rc=$?
  printf '%s\n' "$output"
  summary=${output##*$'\n'}
  if [ "$rc" -eq 0 ] && [[ "$summary" =~ ^'== check: ok='[0-9]+' diff=0 (agent: PENDING)'$ ]]; then
    return 0
  fi
  if [ "$rc" -eq 1 ] && [[ "$summary" =~ ^'== check: ok='[0-9]+' diff='[1-9][0-9]*' (agent: PENDING)'$ ]]; then
    return 1
  fi
  return 2
}

if grep -Fxq -- "$MACHINE" <<< "$machines"; then
  running=$(orb list --running --quiet) || fail "OrbStack에서 Machine 실행 상태를 조회하지 못했습니다."
  if ! grep -Fxq -- "$MACHINE" <<< "$running"; then
    printf '[INFO] 기존 Machine 기동: %s\n' "$MACHINE"
    orb start "$MACHINE" || fail "Machine 기동 실패: $MACHINE"
  fi
  orb -m "$MACHINE" true || fail "Machine에 연결하지 못했습니다: $MACHINE"

  check_rc=0
  environment_check || check_rc=$?
  case "$check_rc" in
    0) machine_result='기존 설정 확인';;
    1)
      [ "$REPAIR" -eq 1 ] || fail "설정 차이가 있습니다. 위 [DIFF]를 검토한 뒤 복구하려면 같은 명령에 --repair를 추가하세요."
      "$BOOTSTRAP" --machine "$MACHINE" apply --allow-existing || fail "기존 Machine 설정 복구 실패: $MACHINE"
      environment_check || fail "설정 복구 후 점검 실패: $MACHINE"
      machine_result='기존 설정 복구';;
    *) fail "기존 Machine 설정 점검을 완료하지 못했습니다: $MACHINE";;
  esac
else
  printf '[INFO] 새 Machine 구축: %s\n' "$MACHINE"
  "$BOOTSTRAP" --machine "$MACHINE" all || fail "새 Machine 환경 구축 실패: $MACHINE"
  machine_result='새 환경 구축'
fi

# Install inside the Machine. The binary is streamed on stdin without a Mac-home mount.
IFS= read -r -d '' agent_setup <<'BASH'
set -u
dest=$1
expected_sha=$2
metadata='root:agent-core 750'
fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

verify_file() {
  local actual_sha actual_metadata
  [ ! -L "$1" ] && [ -f "$1" ] || fail "Agent 경로에 일반 파일이 아닌 항목이 있습니다: $1"
  actual_sha=$(sha256sum < "$1") || fail "Agent 파일의 SHA-256을 읽지 못했습니다: $1"
  actual_sha=${actual_sha%% *}
  [ "$actual_sha" = "$expected_sha" ] || fail "Agent 파일 SHA-256 불일치: $1 (예상: $expected_sha, 실제: $actual_sha)"
  actual_metadata=$(stat -c '%U:%G %a' -- "$1") || fail "Agent 파일의 소유권과 권한을 읽지 못했습니다: $1"
  [ "$actual_metadata" = "$metadata" ] || fail "Agent 파일 소유권·권한 불일치: $1 (예상: $metadata, 실제: $actual_metadata)"
}

require_agent_stopped() {
  local rc=0
  # Linux comm is limited to 15 characters. Also recognize the executable in argv[0].
  pgrep -x 'agent-app-linux' >/dev/null || rc=$?
  case "$rc" in
    0) fail "Agent가 실행 중입니다. 기존 프로세스를 유지하며 설치를 중단합니다.";;
    1) ;;
    *) fail "Agent 프로세스 상태를 확인하지 못했습니다.";;
  esac
  rc=0
  pgrep -f '^[^[:space:]]*/agent-app-linux-x86([[:space:]]|$)' >/dev/null || rc=$?
  case "$rc" in
    0) fail "Agent가 실행 중입니다. 기존 프로세스를 유지하며 설치를 중단합니다.";;
    1) ;;
    *) fail "Agent 프로세스 상태를 확인하지 못했습니다.";;
  esac
}

if [ -e "$dest" ] || [ -L "$dest" ]; then
  verify_file "$dest"
  printf '[ OK ] 기존 Agent 사용: %s (SHA-256 일치, root:agent-core 0750)\n' "$dest"
  exit 0
fi

require_agent_stopped
stage=$(mktemp -d -- "${dest%/*}/.prepare-demo.XXXXXX") || fail "Agent 설치 임시 디렉터리를 만들지 못했습니다."
trap 'rm -f -- "$stage/agent"; rmdir -- "$stage"' EXIT
install -o root -g agent-core -m 0750 /dev/stdin "$stage/agent" || fail "Agent 전송 또는 임시 파일 설치 실패"
verify_file "$stage/agent"
require_agent_stopped
# Publish the verified file atomically. ln refuses to replace an existing path.
ln -T -- "$stage/agent" "$dest" || fail "Agent 파일을 배치하지 못했습니다. 기존 경로를 유지합니다: $dest"
verify_file "$dest"
printf '[ OK ] Agent 설치 완료: %s (SHA-256 일치, root:agent-core 0750)\n' "$dest"
BASH

orb -m "$MACHINE" sudo bash -c "$agent_setup" _ "$AGENT_DEST" "$AGENT_SHA" < "$AGENT_SRC" ||
  fail "Agent 준비 실패: 기존 파일이 있으면 위 점검 결과를 Owner에게 확인하세요."

printf '[INFO] 최종 환경 점검: %s\n' "$MACHINE"
environment_check || fail "최종 환경 점검 실패: $MACHINE"
printf '[DONE] 실습 준비 완료: %s (%s, Agent 파일 검증 완료)\n' "$MACHINE" "$machine_result"
printf 'Agent 기동과 모니터링 시연: docs/peer-review.md\n'
