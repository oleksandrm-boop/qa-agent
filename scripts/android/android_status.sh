#!/usr/bin/env bash
# Read-only Android test environment status: SDK, adb, devices, AVDs, Appium, scrcpy.
set -euo pipefail

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  cat <<'USAGE'
Usage: android_status.sh

Prints the state of the Android toolchain. Read-only; starts no server except
that `adb devices` may start the adb daemon if it is not running.

Environment: ANDROID_HOME (or ANDROID_SDK_ROOT), ANDROID_SERIAL (optional),
APP_PACKAGE (optional; reports whether it is installed), AVD_NAME, APPIUM_PORT (4723).
USAGE
  exit 0
fi

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
APPIUM_PORT="${APPIUM_PORT:-4723}"
have() { command -v "$1" >/dev/null 2>&1; }
row() { printf '%-14s %s\n' "$1" "$2"; }

if [[ -n "$SDK" && -d "$SDK" ]]; then row "SDK" "present"; else row "SDK" "MISSING (set ANDROID_HOME)"; fi

ADB="adb"
if ! have adb && [[ -x "$SDK/platform-tools/adb" ]]; then ADB="$SDK/platform-tools/adb"; fi
if have "$ADB" || [[ -x "$ADB" ]]; then
  row "adb" "$("$ADB" version | head -n1)"
  echo "devices:"
  "$ADB" devices -l | tail -n +2 | sed '/^$/d; s/^/  /' || true
  if [[ -n "${ANDROID_SERIAL:-}" ]]; then
    state="$("$ADB" -s "$ANDROID_SERIAL" get-state 2>/dev/null || echo not-found)"
    row "target" "ANDROID_SERIAL state: $state"
    if [[ -n "${APP_PACKAGE:-}" && "$state" == device ]]; then
      if "$ADB" -s "$ANDROID_SERIAL" shell pm list packages "$APP_PACKAGE" 2>/dev/null | grep -qx "package:$APP_PACKAGE"; then
        row "app" "$APP_PACKAGE installed"
      else
        row "app" "$APP_PACKAGE NOT installed"
      fi
    fi
  else
    row "target" "ANDROID_SERIAL not set (adb needs exactly one device)"
  fi
else
  row "adb" "MISSING"
fi

EMU="emulator"
if ! have emulator && [[ -x "$SDK/emulator/emulator" ]]; then EMU="$SDK/emulator/emulator"; fi
if have "$EMU" || [[ -x "$EMU" ]]; then
  echo "avds:"; "$EMU" -list-avds | sed 's/^/  /'
  [[ -n "${AVD_NAME:-}" ]] && row "AVD_NAME" "$AVD_NAME"
else
  row "emulator" "not installed"
fi

if have appium; then
  row "appium" "$(appium --version 2>/dev/null || echo unknown)"
  if have curl && curl -fsS --max-time 2 "http://127.0.0.1:${APPIUM_PORT}/status" >/dev/null 2>&1; then
    row "appium server" "listening on $APPIUM_PORT"
  else
    row "appium server" "not listening on $APPIUM_PORT"
  fi
else
  row "appium" "not installed"
fi
if have scrcpy; then row "scrcpy" "$(scrcpy --version | head -n1)"; else row "scrcpy" "not installed"; fi
