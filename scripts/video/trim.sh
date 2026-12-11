#!/usr/bin/env bash
# Trim a video to [start, end) with frame-accurate re-encode.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: trim.sh -i INPUT -o OUTPUT --start SEC [--end SEC | --duration SEC] [--dry-run]
Cuts INPUT to the given range (seconds or HH:MM:SS) and re-encodes (H.264/AAC).
Env: QA_VIDEO_CRF, QA_VIDEO_PRESET.
U
}
in=""; out=""; start="0"; end=""; dur=""
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --start) start="$2"; shift 2;;
  --end) end="$2"; shift 2;; --duration) dur="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"; enc_args
range=(-ss "$start")
[ -n "$end" ] && range+=(-to "$end")
[ -n "$dur" ] && range+=(-t "$dur")
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" "${range[@]}" "${ENC[@]}" "$out"
