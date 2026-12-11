#!/usr/bin/env bash
# Concatenate clips into one MP4, normalising size, fps and audio so mixed inputs join cleanly.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: concat.sh -o OUTPUT [--size 1280x720] [--fps N] [--dry-run] CLIP1 CLIP2 [CLIP3 ...]
Every clip is scaled/padded to --size and resampled to --fps; clips without audio get silence.
U
}
out=""; size="1280x720"; fps="$FPS"; clips=()
while [ $# -gt 0 ]; do case "$1" in
  -o) out="$2"; shift 2;; --size) size="$2"; shift 2;; --fps) fps="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; -*) die "unknown argument: $1";; *) clips+=("$1"); shift;; esac; done
need "$FFMPEG"; require_output "$out"; enc_args
[ ${#clips[@]} -ge 1 ] || die "give at least one clip"
w="${size%x*}"; h="${size#*x}"
inputs=(); fc=""; labels=""; n=0
for c in "${clips[@]}"; do
  [ "$DRY_RUN" = 1 ] || [ -f "$c" ] || die "clip not found: $c"
  inputs+=(-i "$c")
  fc+="[${n}:v]scale=${w}:${h}:force_original_aspect_ratio=decrease,pad=${w}:${h}:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,fps=${fps},format=yuv420p[v${n}];"
  if [ "$DRY_RUN" = 0 ] && ! has_audio "$c"; then
    d="$(duration_of "$c")"
    fc+="anullsrc=r=48000:cl=stereo,atrim=0:${d},asetpts=N/SR/TB[a${n}];"
  else
    fc+="[${n}:a]aresample=48000,aformat=channel_layouts=stereo[a${n}];"
  fi
  labels+="[v${n}][a${n}]"; n=$((n+1))
done
fc+="${labels}concat=n=${n}:v=1:a=1[v][a]"
run "$FFMPEG" -hide_banner -loglevel error -y "${inputs[@]}" -filter_complex "$fc" -map "[v]" -map "[a]" "${ENC[@]}" "$out"
