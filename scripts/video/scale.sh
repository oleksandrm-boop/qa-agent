#!/usr/bin/env bash
# Scale (and letterbox) a video to a target size and optional fps.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: scale.sh -i INPUT -o OUTPUT [--width W] [--height H] [--fps N] [--dry-run]
Keeps aspect ratio and pads with black to exactly WxH (default 1280x720, fps $QA_VIDEO_FPS or 30).
Even dimensions are enforced (H.264 requirement).
U
}
in=""; out=""; w=1280; h=720; fps="$FPS"
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --width) w="$2"; shift 2;; --height) h="$2"; shift 2;;
  --fps) fps="$2"; shift 2;; --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"; enc_args
w=$((w/2*2)); h=$((h/2*2))
vf="scale=${w}:${h}:force_original_aspect_ratio=decrease,pad=${w}:${h}:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,fps=${fps}"
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -vf "$vf" "${ENC[@]}" "$out"
