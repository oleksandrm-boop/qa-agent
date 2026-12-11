#!/usr/bin/env bash
# Read-only environment check. Prints OK / WARN / MISSING per tool; changes nothing.
# Exit code 1 only when a REQUIRED tool is missing. Optional groups are reported as WARN.
set -uo pipefail
req_missing=0
have() { command -v "$1" >/dev/null 2>&1; }
ver() { "$@" 2>&1 | head -1; }
need() { if have "$1"; then echo "OK      $1 ($(ver "$1" "${2:---version}"))"; else echo "MISSING $1  (required)"; req_missing=1; fi; }
opt()  { if have "$1"; then echo "OK      $1 ($(ver "$1" "${2:---version}"))"; else echo "WARN    $1 not found - $3"; fi; }
echo "== Core (required) =="; need bash; need git; need python3
echo "== Claude Code =="; opt claude --version "install Claude Code to use the skills and agents"
echo "== Web testing =="; opt node --version "needed for Playwright scripts"; opt npx --version "needed for Playwright"
if have node && [ -d "${QA_AGENT_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}/scripts/web/node_modules/playwright" ]; then echo "OK      playwright (scripts/web)"; else echo "WARN    playwright not installed - run: (cd scripts/web && npm install && npx playwright install chromium)"; fi
echo "== Recording / video =="; opt ffmpeg -version "needed for video scripts"; opt ffprobe -version "needed for metadata/thumbnail scripts"; opt scrcpy --version "optional Android mirroring/recording"
echo "== Android =="; opt adb version "install Android platform-tools; set ANDROID_HOME"; opt emulator -version "Android emulator (optional)"
echo "== iOS (Linux host) =="; opt idevice_id -h "libimobiledevice-utils"; opt pymobiledevice3 version "pip install pymobiledevice3"; opt appium --version "npm i -g appium && appium driver install xcuitest"
echo "== Reporting =="; if python3 -c "import openpyxl" 2>/dev/null; then echo "OK      python openpyxl"; else echo "WARN    openpyxl missing - pip install -r scripts/reporting/requirements.txt (xlsx reports only)"; fi
echo "== Secret scanning =="; opt gitleaks version "optional but recommended before publishing"
echo; [ "$req_missing" = 0 ] && echo "Required tools present." || { echo "A required tool is missing."; exit 1; }
