#!/usr/bin/env bash
# Burn captions into a video: either an SRT file (subtitles filter) or a single text line (drawtext).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage:
  add_captions.sh -i INPUT -o OUTPUT --srt FILE.srt [--font-size 24] [--dry-run]
  add_captions.sh -i INPUT -o OUTPUT --text "Caption" [--start SEC] [--end SEC] [--font-size 28]
                  [--position bottom|top|center] [--dry-run]
SRT mode needs ffmpeg built with libass; drawtext mode needs libfreetype. Font autodetected (see _common.sh).
U
}
in=""; out=""; srt=""; text=""; s=""; e=""; fsz=""; pos="bottom"
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --srt) srt="$2"; shift 2;; --text) text="$2"; shift 2;;
  --start) s="$2"; shift 2;; --end) e="$2"; shift 2;; --font-size) fsz="$2"; shift 2;; --position) pos="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"; enc_args
[ -n "$srt" ] || [ -n "$text" ] || die "provide --srt or --text"
[ -z "$srt" ] || [ -z "$text" ] || die "use either --srt or --text, not both"
mk_tmp
if [ -n "$srt" ]; then
  [ "$DRY_RUN" = 1 ] || [ -f "$srt" ] || die "SRT not found: $srt"
  [ "$DRY_RUN" = 1 ] || cp "$srt" "$TMP_DIR/subs.srt"   # safe path, no escaping problems
  style="FontSize=${fsz:-24},Outline=2,Shadow=0,MarginV=30,Alignment=2"
  fontdir="$(dirname "$(detect_font regular)")"
  vf="subtitles=filename='$(filter_path "$TMP_DIR/subs.srt")':fontsdir='$(filter_path "$fontdir")':force_style='${style}'"
else
  font="$(detect_font bold)"
  printf '%s' "$text" > "$TMP_DIR/c.txt"
  case "$pos" in top) y="h*0.06";; center) y="(h-text_h)/2";; bottom) y="h-text_h-h*0.08";; *) die "bad --position";; esac
  en=""
  if [ -n "$s" ] && [ -n "$e" ]; then en=":enable='between(t,${s},${e})'"; fi
  vf="drawtext=fontfile='$(filter_path "$font")':textfile='${TMP_DIR}/c.txt':fontcolor=white:fontsize=${fsz:-h/20}:box=1:boxcolor=black@0.6:boxborderw=12:x=(w-text_w)/2:y=${y}${en}"
fi
run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -vf "$vf" "${ENC[@]}" "$out"
