#!/usr/bin/env bash
# Generate an outro / completion-message card. Thin wrapper over title_card.sh with outro defaults.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  cat <<'U'
Usage: outro_card.sh -o OUTPUT [--text "You're all set!"] [--subtitle "Need help? Contact support."]
                     [--duration 4] [--size 1280x720] [--dry-run]
Accepts every option of title_card.sh; only the defaults differ (text, subtitle, duration 4).
U
  exit 0
fi
args=("$@")
has() { for a in "${args[@]}"; do [ "$a" = "$1" ] && return 0; done; return 1; }
has --text || args+=(--text "You're all set!")
has --subtitle || args+=(--subtitle "Thank you for watching")
has --duration || args+=(--duration 4)
exec "$here/title_card.sh" "${args[@]}"
