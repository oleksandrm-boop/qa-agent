#!/usr/bin/env bash
# Generate a title card clip (solid background, centred text, silent audio track).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage: title_card.sh -o OUTPUT --text "Title" [--subtitle "Sub"] [--duration 3] [--size 1280x720]
                     [--bg 0x1f2937] [--fg white] [--fps N] [--dry-run]
Text is read from files internally, so quotes/colons are safe. Font: $QA_FONT, else fc-match, else known paths.
U
}
out=""; text=""; sub=""; dur=3; size="1280x720"; bg="0x1f2937"; fg="white"; fps="$FPS"
while [ $# -gt 0 ]; do case "$1" in
  -o) out="$2"; shift 2;; --text) text="$2"; shift 2;; --subtitle) sub="$2"; shift 2;;
  --duration) dur="$2"; shift 2;; --size) size="$2"; shift 2;; --bg) bg="$2"; shift 2;; --fg) fg="$2"; shift 2;;
  --fps) fps="$2"; shift 2;; --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_output "$out"; enc_args
[ -n "$text" ] || die "--text is required"
mk_tmp
font="$(detect_font bold)"; fontp="$(filter_path "$font")"
printf '%s' "$text" > "$TMP_DIR/t.txt"
w="${size%x*}"; h="${size#*x}"
vf="drawtext=fontfile='${fontp}':textfile='${TMP_DIR}/t.txt':fontcolor=${fg}:fontsize=h/12:x=(w-text_w)/2:y=(h-text_h)/2-h/20"
if [ -n "$sub" ]; then
  printf '%s' "$sub" > "$TMP_DIR/s.txt"
  vf="$vf,drawtext=fontfile='${fontp}':textfile='${TMP_DIR}/s.txt':fontcolor=${fg}@0.8:fontsize=h/24:x=(w-text_w)/2:y=(h/2)+h/16"
fi
run "$FFMPEG" -hide_banner -loglevel error -y -f lavfi -i "color=c=${bg}:s=${w}x${h}:r=${fps}:d=${dur}" \
  -f lavfi -i "anullsrc=r=48000:cl=stereo" -t "$dur" -vf "$vf" -shortest "${ENC[@]}" "$out"
