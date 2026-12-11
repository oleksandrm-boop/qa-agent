#!/usr/bin/env bash
# Extract a single frame as PNG/JPG.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; . "$here/_common.sh"
usage() { echo "Usage: thumbnail.sh -i INPUT -o OUTPUT.(png|jpg) [--at SEC] [--dry-run]   (default --at 1)"; }
in=""; out=""; at="1"
while [ $# -gt 0 ]; do case "$1" in
  -i) in="$2"; shift 2;; -o) out="$2"; shift 2;; --at) at="$2"; shift 2;;
  --dry-run) DRY_RUN=1; shift;; -h|--help) usage; exit 0;; *) die "unknown argument: $1";; esac; done
need "$FFMPEG"; require_input "$in"; require_output "$out"
run "$FFMPEG" -hide_banner -loglevel error -y -ss "$at" -i "$in" -frames:v 1 "$out"
