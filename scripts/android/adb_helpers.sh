#!/usr/bin/env bash
# adb helper commands for test sessions. Run as a script or source for the functions.
# Every command targets ANDROID_SERIAL when set. Anything destructive is opt-in.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: adb_helpers.sh [--dry-run] <command> [args]

Commands
  install <apk>                 install/replace an APK (adb install -r)
  launch                        start APP_PACKAGE via its launcher activity
  stop                          force-stop APP_PACKAGE
  clear-data --yes              wipe APP_PACKAGE data (refuses without --yes)
  grant <permission>            pm grant APP_PACKAGE <android.permission.X>
  revoke <permission>           pm revoke
  screenshot [name]             PNG into $QA_EVIDENCE_DIR (default evidence/android)
  record-start [name]           start screenrecord on the device (max 180 s per file)
  record-stop [name]            stop it and pull the file to the evidence dir
  logcat-start [name]           capture logcat to the evidence dir in the background
  logcat-stop                   stop the capture
  crashes <logfile>             filter a log for crashes / ANR / fatal exceptions
  network offline|online        toggle wifi and mobile data via svc (needs adb shell)
  deeplink <uri>                open a VIEW intent for APP_PACKAGE
  help

Environment: ANDROID_SERIAL, APP_PACKAGE, ANDROID_HOME, QA_EVIDENCE_DIR.
--dry-run prints the adb commands for state-changing actions without running them.
USAGE
}

DRY=0
if [[ "${1:-}" == "--dry-run" ]]; then DRY=1; shift; fi

EVID="${QA_EVIDENCE_DIR:-evidence/android}"
STATE="${ANDROID_QA_STATE_DIR:-${TMPDIR:-/tmp}/android-qa-state}"
ADB_BIN="${ADB:-adb}"
if ! command -v "$ADB_BIN" >/dev/null 2>&1 && [[ -n "${ANDROID_HOME:-}" && -x "$ANDROID_HOME/platform-tools/adb" ]]; then
  ADB_BIN="$ANDROID_HOME/platform-tools/adb"
fi

adb_() {
  local a=("$ADB_BIN")
  [[ -n "${ANDROID_SERIAL:-}" ]] && a+=(-s "$ANDROID_SERIAL")
  if [[ $DRY -eq 1 ]]; then echo "dry-run: ${a[*]} $*"; return 0; fi
  "${a[@]}" "$@"
}
need_pkg() { [[ -n "${APP_PACKAGE:-}" ]] || { echo "APP_PACKAGE is required" >&2; exit 2; }; }
ts() { date +%Y%m%dT%H%M%S; }

cmd="${1:-help}"; shift || true
case "$cmd" in
  install)
    [[ -f "${1:-}" ]] || { echo "usage: install <apk>" >&2; exit 2; }
    adb_ install -r "$1" ;;
  launch)
    need_pkg
    adb_ shell monkey -p "$APP_PACKAGE" -c android.intent.category.LAUNCHER 1 ;;
  stop)
    need_pkg; adb_ shell am force-stop "$APP_PACKAGE" ;;
  clear-data)
    need_pkg
    [[ "${1:-}" == "--yes" ]] || { echo "refusing: clear-data erases app data; pass --yes" >&2; exit 2; }
    adb_ shell pm clear "$APP_PACKAGE" ;;
  grant)
    need_pkg; adb_ shell pm grant "$APP_PACKAGE" "${1:?permission required}" ;;
  revoke)
    need_pkg; adb_ shell pm revoke "$APP_PACKAGE" "${1:?permission required}" ;;
  screenshot)
    mkdir -p "$EVID"; out="$EVID/$(ts)-${1:-screen}.png"
    if [[ $DRY -eq 1 ]]; then echo "dry-run: adb exec-out screencap -p > $out"; else
      adb_ exec-out screencap -p >"$out"; echo "$out"; fi ;;
  record-start)
    mkdir -p "$STATE"; name="${1:-rec}"
    echo "/sdcard/qa-$name.mp4" >"$STATE/record.path"
    if [[ $DRY -eq 1 ]]; then echo "dry-run: adb shell screenrecord /sdcard/qa-$name.mp4 (background)"; else
      adb_ shell screenrecord --time-limit 180 "/sdcard/qa-$name.mp4" >/dev/null 2>&1 &
      echo $! >"$STATE/record.pid"; echo "recording to device:/sdcard/qa-$name.mp4"; fi ;;
  record-stop)
    [[ -f "$STATE/record.path" ]] || { echo "no recording started" >&2; exit 1; }
    remote="$(cat "$STATE/record.path")"
    # SIGINT lets screenrecord finalize the mp4 container.
    adb_ shell pkill -2 screenrecord || true
    [[ $DRY -eq 1 ]] || { sleep 2; rm -f "$STATE/record.pid"; }
    mkdir -p "$EVID"; out="$EVID/$(ts)-${1:-recording}.mp4"
    adb_ pull "$remote" "$out"
    adb_ shell rm -f "$remote"
    [[ $DRY -eq 1 ]] || rm -f "$STATE/record.path" ;;
  logcat-start)
    mkdir -p "$EVID" "$STATE"; out="$EVID/$(ts)-${1:-logcat}.log"
    if [[ $DRY -eq 1 ]]; then echo "dry-run: adb logcat -v threadtime > $out (background)"; else
      adb_ logcat -c
      adb_ logcat -v threadtime >"$out" 2>&1 &
      echo $! >"$STATE/logcat.pid"; echo "$out"; fi ;;
  logcat-stop)
    if [[ -f "$STATE/logcat.pid" ]]; then kill "$(cat "$STATE/logcat.pid")" 2>/dev/null || true; rm -f "$STATE/logcat.pid"; echo stopped
    else echo "no logcat capture running"; fi ;;
  crashes)
    f="${1:?logfile required}"
    grep -nE 'FATAL EXCEPTION|ANR in |Process: .*PID|AndroidRuntime: |Fatal signal|has died' "$f" || echo "no crash markers found" ;;
  network)
    case "${1:-}" in
      offline) adb_ shell svc wifi disable; adb_ shell svc data disable ;;
      online)  adb_ shell svc wifi enable;  adb_ shell svc data enable ;;
      *) echo "usage: network offline|online" >&2; exit 2 ;;
    esac ;;
  deeplink)
    need_pkg
    adb_ shell am start -a android.intent.action.VIEW -d "${1:?uri required}" "$APP_PACKAGE" ;;
  help|-h|--help) usage ;;
  *) echo "unknown command: $cmd" >&2; usage >&2; exit 2 ;;
esac
