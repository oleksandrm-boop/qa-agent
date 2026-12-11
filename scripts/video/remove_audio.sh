#!/usr/bin/env bash
# Strip all audio streams (video is stream-copied, no re-encode).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { echo "Usage: remove_audio.sh -i INPUT -o OUTPUT [--dry-run]"; }
in=""; out=""
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --dry-run) DRY_RUN=1; shift;;
  -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -an -c:v copy -movflags +faststart "$out"
