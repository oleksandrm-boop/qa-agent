#!/usr/bin/env bash
# Link (default) or copy the framework's skills and subagents into a Claude Code scope.
# Never overwrites an existing entry that it did not create. Idempotent. Use --dry-run first.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCOPE="project"; TARGET=""; MODE="link"; DRY=0
usage() { cat <<USAGE
Usage: install.sh [--scope project|user] [--target DIR] [--copy] [--dry-run]
  --scope project  install into <TARGET>/.claude (default TARGET: current directory)
  --scope user     install into ~/.claude
  --target DIR     project directory for --scope project
  --copy           copy files instead of symlinking (symlinks keep updates in sync)
  --dry-run        print what would happen, change nothing
Existing files or links that point elsewhere are skipped and reported.
USAGE
}
while [ $# -gt 0 ]; do case "$1" in
  --scope) SCOPE="$2"; shift 2;; --target) TARGET="$2"; shift 2;; --copy) MODE="copy"; shift;;
  --dry-run) DRY=1; shift;; -h|--help) usage; exit 0;; *) echo "unknown option $1" >&2; usage; exit 2;; esac; done
case "$SCOPE" in
  project) DEST="${TARGET:-$PWD}/.claude";;
  user) DEST="$HOME/.claude";;
  *) echo "invalid scope" >&2; exit 2;;
esac
[ "$DEST" = "$HERE/.claude" ] && { echo "Target is the framework itself; nothing to install."; exit 0; }
run() { if [ "$DRY" = 1 ]; then echo "DRY  $*"; else "$@"; fi; }
installed=0; skipped=0
place() { # src dst
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then echo "OK   already linked: $dst"; return; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then echo "SKIP exists, not touched: $dst"; skipped=$((skipped+1)); return; fi
  run mkdir -p "$(dirname "$dst")"
  if [ "$MODE" = link ]; then run ln -s "$src" "$dst"; else run cp -R "$src" "$dst"; fi
  echo "ADD  $dst"; installed=$((installed+1))
}
shopt -s nullglob
for d in "$HERE"/.claude/skills/*/; do n="$(basename "$d")"; place "${d%/}" "$DEST/skills/$n"; done
for f in "$HERE"/.claude/agents/*.md; do place "$f" "$DEST/agents/$(basename "$f")"; done
echo "Done: $installed added, $skipped skipped (dry-run=$DRY, mode=$MODE, dest=$DEST)"
