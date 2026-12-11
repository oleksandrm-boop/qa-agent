#!/usr/bin/env bash
# Regression test for the lock fd-inheritance pitfall (see scripts/ios/lib/lock.sh).
# Uses only `sleep` as the long-lived child; touches no device and no service.
set -euo pipefail

if [[ "${1:-}" == "--help" ]]; then
  echo "Usage: $0   (no arguments; runs two scenarios with a harmless sleep child)"
  exit 0
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../scripts/ios/lib/lock.sh
source "$ROOT/scripts/ios/lib/lock.sh"

TMP="$(mktemp -d)"
LOCK="$TMP/preflight.lock"
CHILD_PIDS="$TMP/pids"
: >"$CHILD_PIDS"
cleanup() {
  while read -r p; do kill "$p" 2>/dev/null || true; done <"$CHILD_PIDS"
  rm -rf "$TMP"
}
trap cleanup EXIT

fail=0

# Run a "preflight" in a child bash: take the lock, start sleep, exit.
# $1 = naive|fixed. The sleep PID is appended to CHILD_PIDS.
fake_preflight() {
  local mode="$1"
  QA_LOCK_FD=8 LOCK="$LOCK" MODE="$mode" LIB="$ROOT/scripts/ios/lib/lock.sh" PIDS="$CHILD_PIDS" TMPD="$TMP" \
  bash -c '
    set -euo pipefail
    source "$LIB"
    qa_lock_acquire "$LOCK" 2
    if [[ "$MODE" == naive ]]; then
      sleep 30 >/dev/null 2>&1 </dev/null &
      echo $! >>"$PIDS"
    else
      pid="$(qa_spawn_detached "$TMPD/child.log" sleep 30)"
      echo "$pid" >>"$PIDS"
    fi
  '
}

# Can another process take the lock right now (1s budget)?
lock_is_free() {
  ( exec 7>"$LOCK"; flock -w 1 7 )
}

echo "Scenario 1: naive child inherits the lock fd (expected: lock stays held)"
fake_preflight naive
if lock_is_free; then
  echo "  FAIL: lock was free, the pitfall did not reproduce (test is not proving anything)"
  fail=1
else
  echo "  OK: reproduced - lock still held after the preflight exited"
fi
cleanup_children() { while read -r p; do kill "$p" 2>/dev/null || true; done <"$CHILD_PIDS"; : >"$CHILD_PIDS"; sleep 0.3; }
cleanup_children

echo "Scenario 2: child started with the lock fd closed (expected: lock released)"
fake_preflight fixed
if lock_is_free; then
  echo "  OK: lock released while the long-lived child is still running"
else
  echo "  FAIL: lock still held; fd leaked to the child"
  fail=1
fi
cleanup_children

echo "Scenario 3: qa_with_lock subshell releases the lock on return"
qa_with_lock "$LOCK" 2 true
if lock_is_free; then echo "  OK"; else echo "  FAIL"; fail=1; fi

if [[ $fail -eq 0 ]]; then echo "PASS: test_preflight_lock"; else echo "FAILED: test_preflight_lock"; fi
exit $fail
