#!/usr/bin/env bash
# Start an Android emulator AVD. Dry-run by default: prints the command only.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: emulator_start.sh [--run] [--headless] [--wipe-data] [--help]

Default is a dry run that prints the emulator command. With --run the emulator
is started detached; log goes to $ANDROID_QA_STATE_DIR/emulator.log.

  --headless   add -no-window -no-audio (CI-like)
  --wipe-data  add -wipe-data (erases the AVD user data; opt-in)

Environment: ANDROID_HOME (required), AVD_NAME (required),
ANDROID_QA_STATE_DIR (default ${TMPDIR:-/tmp}/android-qa-state)
USAGE
}
RUN=0 HEADLESS=0 WIPE=0
for a in "$@"; do
  case "$a" in
    --run) RUN=1 ;; --headless) HEADLESS=1 ;; --wipe-data) WIPE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $a" >&2; usage >&2; exit 2 ;;
  esac
done
: "${AVD_NAME:?AVD_NAME is required}"
: "${ANDROID_HOME:?ANDROID_HOME is required}"
EMU="$ANDROID_HOME/emulator/emulator"
cmd=("$EMU" -avd "$AVD_NAME" -no-snapshot-save)
[[ $HEADLESS -eq 1 ]] && cmd+=(-no-window -no-audio)
[[ $WIPE -eq 1 ]] && cmd+=(-wipe-data)

if [[ $RUN -eq 0 ]]; then
  echo "dry-run (pass --run to start): ${cmd[*]}"
  exit 0
fi
[[ -x "$EMU" ]] || { echo "emulator binary not found: $EMU" >&2; exit 1; }
STATE="${ANDROID_QA_STATE_DIR:-${TMPDIR:-/tmp}/android-qa-state}"
mkdir -p "$STATE"
nohup "${cmd[@]}" >"$STATE/emulator.log" 2>&1 </dev/null &
echo "emulator pid $! (log: $STATE/emulator.log)"
echo "wait for boot: adb wait-for-device shell 'while [ \"\$(getprop sys.boot_completed)\" != 1 ]; do sleep 1; done'"
