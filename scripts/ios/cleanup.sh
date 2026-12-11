#!/usr/bin/env bash
# Remove a stale preflight lock and stop the Appium that preflight started.
# Only touches files under IOS_QA_STATE_DIR and the PID recorded there.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: cleanup.sh [--dry-run] [--kill-appium] [--help]

  --kill-appium  stop the Appium recorded in $IOS_QA_STATE_DIR/appium.pid
  --dry-run      only report what would be done

Reports which processes still hold the lock file. The lock file is removed only
when no process holds it (flock -n succeeds). Holders are never killed unless
they are the recorded Appium and --kill-appium is given.

Environment: IOS_QA_STATE_DIR (default ${TMPDIR:-/tmp}/ios-qa-state)
USAGE
}
DRY=0 KILL=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;; --kill-appium) KILL=1 ;; -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

STATE_DIR="${IOS_QA_STATE_DIR:-${TMPDIR:-/tmp}/ios-qa-state}"
LOCK="$STATE_DIR/preflight.lock"
PIDF="$STATE_DIR/appium.pid"
[[ -d "$STATE_DIR" ]] || { echo "nothing to clean: $STATE_DIR does not exist"; exit 0; }

if [[ -e "$LOCK" ]]; then
  if ( exec 7>"$LOCK"; flock -n 7 ); then
    echo "lock is free"
  else
    echo "lock is held. Holders:"
    if command -v fuser >/dev/null 2>&1; then fuser -v "$LOCK" 2>&1 || true; else echo "  (fuser not installed)"; fi
    echo "  A long-lived child (often Appium) that inherited the lock fd is the usual cause."
  fi
fi

if [[ -f "$PIDF" ]]; then
  pid="$(cat "$PIDF")"
  if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
    echo "recorded Appium pid $pid is running"
    if [[ $KILL -eq 1 ]]; then
      if [[ $DRY -eq 1 ]]; then echo "dry-run: would send SIGTERM to $pid"; else kill "$pid" && echo "sent SIGTERM to $pid"; fi
    fi
  else
    echo "recorded Appium pid is not running"
    [[ $DRY -eq 1 ]] || rm -f "$PIDF"
  fi
fi

if [[ $DRY -eq 0 && -e "$LOCK" ]] && ( exec 7>"$LOCK"; flock -n 7 ); then
  rm -f "$LOCK"; echo "removed stale lock file"
fi
