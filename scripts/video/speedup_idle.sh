#!/usr/bin/env bash
# Speed up a time range (e.g. an idle wait) or list frozen sections to help you choose ranges.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { cat <<'U'
Usage:
  speedup_idle.sh -i INPUT --detect [--min-freeze 2]            # print frozen intervals (freezedetect)
  speedup_idle.sh -i INPUT -o OUTPUT --range START:END --factor 4 [--dry-run]
Speeds only the given range by FACTOR (>1); the rest is untouched. Audio in the range is sped with atempo.
Optional helper: review the detected ranges yourself before applying - frozen frames may be meaningful.
U
}
in=""; out=""; range=""; factor=""; detect=0; minf=2
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --range) range="$2"; shift 2;; --factor) factor="$2"; shift 2;;
  --detect) detect=1; shift;; --min-freeze) minf="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"
if [ "$detect" = 1 ]; then
  run "$FFMPEG" -hide_banner -nostats -i "$in" -vf "freezedetect=n=-60dB:d=${minf}" -an -f null - 2>&1 | grep -E "freeze_(start|end|duration)" || echo "no frozen sections >= ${minf}s"
  exit 0
fi
require_output "$out"; enc_args
[ -n "$range" ] && [ -n "$factor" ] || die "--range and --factor are required (or use --detect)"
s="${range%%:*}"; e="${range##*:}"
awk -v f="$factor" 'BEGIN{exit !(f>1)}' || die "--factor must be > 1"
atempo_chain() { awk -v f="$1" 'BEGIN{o="";while(f>2){o=o "atempo=2.0,";f/=2}printf "%satempo=%.4f",o,f}'; }
at="$(atempo_chain "$factor")"
if [ "$DRY_RUN" = 1 ] || has_audio "$in"; then
  fc="[0:v]trim=0:${s},setpts=PTS-STARTPTS[v0];[0:a]atrim=0:${s},asetpts=PTS-STARTPTS[a0];"
  fc+="[0:v]trim=${s}:${e},setpts=(PTS-STARTPTS)/${factor}[v1];[0:a]atrim=${s}:${e},asetpts=PTS-STARTPTS,${at}[a1];"
  fc+="[0:v]trim=${e},setpts=PTS-STARTPTS[v2];[0:a]atrim=${e},asetpts=PTS-STARTPTS[a2];"
  fc+="[v0][a0][v1][a1][v2][a2]concat=n=3:v=1:a=1[v][a]"
  run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -filter_complex "$fc" -map "[v]" -map "[a]" "${ENC[@]}" "$out"
else
  fc="[0:v]trim=0:${s},setpts=PTS-STARTPTS[v0];[0:v]trim=${s}:${e},setpts=(PTS-STARTPTS)/${factor}[v1];[0:v]trim=${e},setpts=PTS-STARTPTS[v2];[v0][v1][v2]concat=n=3:v=1:a=0[v]"
  run "$FFMPEG" -hide_banner -loglevel error -y -i "$in" -filter_complex "$fc" -map "[v]" "${ENC[@]}" "$out"
fi
