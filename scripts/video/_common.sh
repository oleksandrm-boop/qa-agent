#!/usr/bin/env bash
# Shared helpers for scripts/video/*.sh. Source this file; do not execute it.
# Environment knobs: QA_FONT (font file), QA_VIDEO_CRF (default 23), QA_VIDEO_PRESET (default medium),
#                    QA_VIDEO_FPS (default 30), FFMPEG / FFPROBE (binaries).

FFMPEG="${FFMPEG:-ffmpeg}"
FFPROBE="${FFPROBE:-ffprobe}"
DRY_RUN=0
CRF="${QA_VIDEO_CRF:-23}"
PRESET="${QA_VIDEO_PRESET:-medium}"
FPS="${QA_VIDEO_FPS:-30}"

die() { echo "error: $*" >&2; exit 2; }
need() { command -v "$1" >/dev/null 2>&1 || die "required tool not found: $1"; }

# run <cmd...>: print the command in dry-run mode, execute otherwise.
run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '[dry-run]'; printf ' %q' "$@"; printf '\n'
  else
    "$@"
  fi
}

# Standard H.264/AAC encode options (web-friendly, plays on phones and browsers).
enc_args() {
  ENC=(-c:v libx264 -preset "$PRESET" -crf "$CRF" -pix_fmt yuv420p -c:a aac -b:a 128k -ar 48000 -movflags +faststart)
}

# Autodetect a TrueType/OpenType font. Order: $QA_FONT, fc-match, well-known paths.
detect_font() {
  local weight="${1:-bold}" f=""
  if [ -n "${QA_FONT:-}" ]; then
    [ -f "$QA_FONT" ] || die "QA_FONT is set but not a file: $QA_FONT"
    printf '%s' "$QA_FONT"; return 0
  fi
  if command -v fc-match >/dev/null 2>&1; then
    f="$(fc-match -f '%{file}' "sans-serif:$weight" 2>/dev/null || true)"
    [ -f "$f" ] && { printf '%s' "$f"; return 0; }
  fi
  for f in /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf /usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf \
           /System/Library/Fonts/Helvetica.ttc /Library/Fonts/Arial.ttf /usr/share/fonts/TTF/DejaVuSans-Bold.ttf; do
    [ -f "$f" ] && { printf '%s' "$f"; return 0; }
  done
  die "no usable font found; set QA_FONT=/path/to/font.ttf"
}

# Escape a path for use inside an ffmpeg filter option value (single-quoted).
filter_path() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e "s/'/\\\\'/g" -e 's/:/\\:/g'; }

has_audio() { [ -n "$("$FFPROBE" -v error -select_streams a -show_entries stream=index -of csv=p=0 "$1" 2>/dev/null)" ]; }
duration_of() { "$FFPROBE" -v error -show_entries format=duration -of csv=p=0 "$1" 2>/dev/null; }
size_of() { "$FFPROBE" -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 "$1" 2>/dev/null; }

require_input() { [ -n "${1:-}" ] || die "missing input (-i)"; if [ "$DRY_RUN" = 0 ]; then [ -f "$1" ] || die "input not found: $1"; fi; }
require_output() { [ -n "${1:-}" ] || die "missing output (-o)"; if [ "$DRY_RUN" = 0 ]; then mkdir -p "$(dirname "$1")"; fi; }

# temp work dir, auto-removed
mk_tmp() { TMP_DIR="$(mktemp -d)"; trap 'rm -rf "$TMP_DIR"' EXIT; }
