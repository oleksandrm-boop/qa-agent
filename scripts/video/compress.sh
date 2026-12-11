#!/usr/bin/env bash
# Produce a delivery-size H.264/AAC MP4 (CRF-based), optionally capping width and fps.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: compress.sh -i INPUT -o OUTPUT [--crf N] [--preset NAME] [--max-width W] [--fps N] [--dry-run]
Defaults: CRF 23 ($QA_VIDEO_CRF), preset medium ($QA_VIDEO_PRESET). Lower CRF = larger/better.
--max-width only shrinks (never upscales). Output has +faststart for web playback.
U
}
in=""; out=""; maxw=""; fps=""
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --crf) CRF="$2"; shift 2;; --preset) PRESET="$2"; shift 2;;
  --max-width) maxw="$2"; shift 2;; --fps) fps="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"; enc_args
vf=()
filters=()
[ -n "$maxw" ] && filters+=("scale='min(${maxw},iw)':-2")
[ -n "$fps" ] && filters+=("fps=${fps}")
if [ ${#filters[@]} -gt 0 ]; then vf=(-vf "$(IFS=,; echo "${filters[*]}")"); fi
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" "${vf[@]}" "${ENC[@]}" "$out"
