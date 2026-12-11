#!/usr/bin/env bash
# Generates synthetic test media (test pattern + sine tone) so the video scripts can be tried
# without any real recording. Usage: make_synthetic_media.sh OUT_DIR
set -euo pipefail
out="${1:?usage: make_synthetic_media.sh OUT_DIR}"
mkdir -p "$out"
ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc=size=1280x720:rate=30:duration=6" \
  -f lavfi -i "sine=frequency=440:sample_rate=48000:duration=6" -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest "$out/clip_a.mp4"
ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=720x1280:rate=24:duration=5" \
  -c:v libx264 -pix_fmt yuv420p "$out/clip_b_portrait_silent.mp4"
echo "created: $out/clip_a.mp4 (with audio), $out/clip_b_portrait_silent.mp4 (portrait, no audio)"
