#!/usr/bin/env bash
# Print codec, resolution, fps, duration, bitrate, audio and size of a media file (ffprobe).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { echo "Usage: inspect_metadata.sh -i INPUT [--json] [--dry-run]"; }
in=""; json=0
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; --json) json=1; shift;; --dry-run) DRY_RUN=1; shift;;
  -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFPROBE"; require_input "$in"
if [ "$json" = 1 ]; then
  run "$FFPROBE" -v error -show_format -show_streams -of json "$in"
else
  run "$FFPROBE" -v error -show_entries format=filename,format_name,duration,size,bit_rate:stream=index,codec_type,codec_name,width,height,avg_frame_rate,sample_rate,channels -of default=noprint_wrappers=1 "$in"
fi
