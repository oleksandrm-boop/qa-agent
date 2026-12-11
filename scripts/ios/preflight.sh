#!/usr/bin/env bash
# iOS physical-device preflight (Linux host). Read-only checks plus an optional
# Appium start. Never installs services and never modifies the device.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/lock.sh
source "$SCRIPT_DIR/lib/lock.sh"

usage() {
  cat <<'USAGE'
Usage: preflight.sh [--start-appium] [--deep] [--dry-run] [--help]

Checks, in order: tools, USB device, pairing, Developer Mode, tunnel service,
Developer Disk Image, Appium, WDA install + signature expiry, optional deep
session check. Exit code 0 = no FAIL; 1 = at least one FAIL.

Options:
  --start-appium  start Appium (detached) if it is not already listening
  --deep          create and close a real Appium session (needs appium_session.py)
  --dry-run       print the commands that would be run for side-effecting steps

Environment (all optional unless noted):
  IOS_QA_UDID          target device; if unset the single connected device is used
  APPIUM_PORT          default 4723
  IOS_QA_BUNDLE_ID     app under test (checked for installation if set)
  WDA_BUNDLE_ID        WebDriverAgent bundle id (checked if set)
  IOS_QA_WDA_EXPIRES   signature expiry date, YYYY-MM-DD (your signing profile's expiry)
  IOS_QA_STATE_DIR     lock/log/pid directory, default ${TMPDIR:-/tmp}/ios-qa-state
  TUNNEL_URL           tunnel daemon HTTP endpoint, default http://127.0.0.1:49151
  TUNNEL_UNIT          systemd unit name to inspect, default ios-tunnel.service
  IOS_QA_LOCK_WAIT     seconds to wait for the lock, default 5
USAGE
}

START_APPIUM=0 DEEP=0 DRY=0
for a in "$@"; do
  case "$a" in
    --start-appium) START_APPIUM=1 ;;
    --deep) DEEP=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $a" >&2; usage >&2; exit 2 ;;
  esac
done

APPIUM_PORT="${APPIUM_PORT:-4723}"
STATE_DIR="${IOS_QA_STATE_DIR:-${TMPDIR:-/tmp}/ios-qa-state}"
TUNNEL_URL="${TUNNEL_URL:-http://127.0.0.1:49151}"
TUNNEL_UNIT="${TUNNEL_UNIT:-ios-tunnel.service}"
UDID="${IOS_QA_UDID:-}"
FAILS=0

pass() { printf 'PASS  %s\n' "$*"; }
warn() { printf 'WARN  %s\n' "$*"; }
fail() { printf 'FAIL  %s\n' "$*"; FAILS=$((FAILS + 1)); }
info() { printf 'INFO  %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

mkdir -p "$STATE_DIR"
qa_lock_acquire "$STATE_DIR/preflight.lock" "${IOS_QA_LOCK_WAIT:-5}" \
  || { fail "lock busy; if no preflight runs, see scripts/ios/cleanup.sh"; exit 1; }

# 1. tools
for t in idevice_id idevicepair ideviceinfo curl; do
  if have "$t"; then pass "tool $t"; else fail "missing tool $t (libimobiledevice / curl)"; fi
done
have pymobiledevice3 && pass "tool pymobiledevice3" || warn "pymobiledevice3 not found (needed for iOS 17+ tunnel / DDI checks)"
have appium && pass "tool appium" || warn "appium not on PATH"

# 2. device on USB
if have idevice_id; then
  mapfile -t DEVS < <(idevice_id -l 2>/dev/null || true)
  if [[ -n "$UDID" ]]; then
    if printf '%s\n' "${DEVS[@]:-}" | grep -qx "$UDID"; then pass "device present on USB"; else fail "configured device not listed by idevice_id (cable, trust, usbmuxd)"; fi
  elif [[ ${#DEVS[@]} -eq 1 && -n "${DEVS[0]}" ]]; then
    UDID="${DEVS[0]}"; pass "single device found; using it"
  elif [[ ${#DEVS[@]} -eq 0 || -z "${DEVS[0]:-}" ]]; then
    fail "no device listed (check cable, unlock phone, usbmuxd running)"
  else
    fail "several devices connected; set IOS_QA_UDID"
  fi
fi
if have systemctl && ! systemctl is-active --quiet usbmuxd 2>/dev/null; then
  warn "usbmuxd service not reported active (may be socket-activated)"
fi

# 3. pairing and 4. developer mode
if [[ -n "$UDID" ]] && have idevicepair; then
  if idevicepair -u "$UDID" validate >/dev/null 2>&1; then pass "pairing valid"; else fail "pairing invalid: unlock the phone, tap Trust, run 'idevicepair -u <udid> pair'"; fi
  mode="$(ideviceinfo -u "$UDID" -q com.apple.security.mac.amfi -k DeveloperModeStatus 2>/dev/null || true)"
  case "$mode" in
    true) pass "Developer Mode enabled" ;;
    false) fail "Developer Mode disabled (Settings > Privacy & Security > Developer Mode)" ;;
    *) warn "Developer Mode status unreadable (older iOS, or locked device)" ;;
  esac
fi

# 5. tunnel service (iOS 17+ RemoteXPC)
if have systemctl; then
  if systemctl --user is-active --quiet "$TUNNEL_UNIT" 2>/dev/null; then pass "tunnel unit active (user scope)";
  elif systemctl is-active --quiet "$TUNNEL_UNIT" 2>/dev/null; then pass "tunnel unit active (system scope)";
  else warn "tunnel unit $TUNNEL_UNIT not active; see config/ios-tunnel.service.template (never auto-installed)"; fi
fi
if curl -fsS --max-time 3 "$TUNNEL_URL" >/dev/null 2>&1; then pass "tunnel daemon answers at $TUNNEL_URL"; else warn "tunnel daemon not answering at $TUNNEL_URL (only required for iOS 17+)"; fi

# 6. Developer Disk Image
if [[ -n "$UDID" ]] && have pymobiledevice3; then
  if timeout 20 pymobiledevice3 mounter list --udid "$UDID" >/dev/null 2>&1; then
    pass "mounter query works (image state shown by 'pymobiledevice3 mounter list')"
  else
    warn "could not query disk images; mount with 'pymobiledevice3 mounter auto-mount --udid <udid>'"
  fi
fi

# 7. Appium
appium_up() { curl -fsS --max-time 3 "http://127.0.0.1:${APPIUM_PORT}/status" >/dev/null 2>&1; }
if appium_up; then
  pass "Appium listening on $APPIUM_PORT"
elif [[ $START_APPIUM -eq 1 ]]; then
  if [[ $DRY -eq 1 ]]; then
    info "dry-run: would start 'appium --port $APPIUM_PORT' detached, log $STATE_DIR/appium.log"
  elif have appium; then
    # Detached with the lock fd closed: see lib/lock.sh for why this matters.
    pid="$(qa_spawn_detached "$STATE_DIR/appium.log" appium --port "$APPIUM_PORT")"
    echo "$pid" >"$STATE_DIR/appium.pid"
    for _ in $(seq 1 30); do appium_up && break; sleep 1; done
    if appium_up; then pass "Appium started (pid $pid)"; else fail "Appium did not come up; see $STATE_DIR/appium.log"; fi
  else
    fail "cannot start Appium: not installed"
  fi
else
  warn "Appium not listening on $APPIUM_PORT (use --start-appium)"
fi

# 8. app + WDA installed, WDA signature expiry
if [[ -n "$UDID" ]] && have ideviceinstaller; then
  apps="$(ideviceinstaller -u "$UDID" -l 2>/dev/null || true)"
  for pair in "IOS_QA_BUNDLE_ID:${IOS_QA_BUNDLE_ID:-}" "WDA_BUNDLE_ID:${WDA_BUNDLE_ID:-}"; do
    label="${pair%%:*}"; id="${pair#*:}"
    [[ -z "$id" ]] && { info "$label not set; skipping install check"; continue; }
    if grep -qF "$id" <<<"$apps"; then pass "$label installed"; else fail "$label not installed on device"; fi
  done
elif [[ -n "$UDID" ]]; then
  warn "ideviceinstaller missing; install checks skipped"
fi
if [[ -n "${IOS_QA_WDA_EXPIRES:-}" ]]; then
  if exp_s="$(date -d "$IOS_QA_WDA_EXPIRES" +%s 2>/dev/null)"; then
    days=$(( (exp_s - $(date +%s)) / 86400 ))
    if (( days < 0 )); then fail "WDA signature expired $((-days)) day(s) ago: re-sign and reinstall"
    elif (( days <= 2 )); then warn "WDA signature expires in $days day(s)"
    else pass "WDA signature valid for $days more day(s)"; fi
  else fail "IOS_QA_WDA_EXPIRES is not a valid date (use YYYY-MM-DD)"; fi
else
  info "IOS_QA_WDA_EXPIRES not set; signature expiry not checked"
fi

# 9. deep check
if [[ $DEEP -eq 1 ]]; then
  if [[ $DRY -eq 1 ]]; then
    info "dry-run: would run appium_session.py create then close"
  elif have python3 && appium_up; then
    if python3 "$SCRIPT_DIR/appium_session.py" create >/dev/null 2>"$STATE_DIR/deep.err"; then
      pass "deep check: session created"
      python3 "$SCRIPT_DIR/appium_session.py" close >/dev/null 2>&1 || true
    else
      fail "deep check: session creation failed ($(tail -n1 "$STATE_DIR/deep.err"))"
    fi
  else
    fail "deep check needs python3 and a running Appium"
  fi
fi

qa_lock_release
if (( FAILS > 0 )); then echo "RESULT: $FAILS failure(s)"; exit 1; fi
echo "RESULT: ok"
