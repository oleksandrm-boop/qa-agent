#!/usr/bin/env bash
# Loudness-normalize audio with EBU R128 loudnorm (single pass); video is stream-copied.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: normalize_audio.sh -i INPUT -o OUTPUT [--target LUFS] [--dry-run]
Defaults: integrated -16 LUFS, true peak -1.5 dBTP, LRA 11. Files without audio are copied unchanged.
U
}
in=""; out=""; target="-16"
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --target) target="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"
if [ "$DRY_RUN" = 0 ] && ! has_audio "$in"; then
  echo "note: no audio stream in $in; copying unchanged" >&2
  run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -c copy "$out"; exit 0
fi
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -af "loudnorm=I=${target}:TP=-1.5:LRA=11" \
  -c:v copy -c:a aac -b:a 128k -ar 48000 -movflags +faststart "$out"
