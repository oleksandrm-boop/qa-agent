#!/usr/bin/env bash
# Draw a coloured rectangle on the video during a time range (to point at a control).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: highlight_box.sh -i INPUT -o OUTPUT --box X:Y:W:H --start SEC --end SEC
                        [--color red] [--thickness 4] [--dry-run]
Coordinates are pixels in the input frame. Repeat the script (or use build_video.py) for several boxes.
U
}
in=""; out=""; box=""; s=""; e=""; color="red"; th=4
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --box) box="$2"; shift 2;; --start) s="$2"; shift 2;;
  --end) e="$2"; shift 2;; --color) color="$2"; shift 2;; --thickness) th="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"; enc_args
[ -n "$box" ] && [ -n "$s" ] && [ -n "$e" ] || die "--box, --start and --end are required"
IFS=: read -r x y w h <<<"$box"
[ -n "${h:-}" ] || die "--box must be X:Y:W:H"
vf="drawbox=x=${x}:y=${y}:w=${w}:h=${h}:color=${color}:t=${th}:enable='between(t,${s},${e})'"
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -vf "$vf" "${ENC[@]}" "$out"
