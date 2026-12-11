#!/usr/bin/env bash
# Create a project config from the template in a target directory (never overwrites).
# Usage: init_project.sh [--target DIR] [--example NAME] [--dry-run]
#   --example NAME  start from examples/configs/NAME.yaml (mobile-only, web-only, api-only, multi-app, mobile-with-admin-portals)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET="$PWD"; EXAMPLE=""; DRY=0
while [ $# -gt 0 ]; do case "$1" in
  --target) TARGET="$2"; shift 2;; --example) EXAMPLE="$2"; shift 2;; --dry-run) DRY=1; shift;;
  -h|--help) sed -n '2,5p' "$0"; exit 0;; *) echo "unknown option $1" >&2; exit 2;; esac; done
SRC="$HERE/templates/project-config.example.yaml"; [ -n "$EXAMPLE" ] && SRC="$HERE/examples/configs/$EXAMPLE.yaml"
[ -f "$SRC" ] || { echo "no such template: $SRC" >&2; exit 2; }
DST="$TARGET/qa.project.yaml"
[ -e "$DST" ] && { echo "SKIP $DST already exists"; exit 0; }
if [ "$DRY" = 1 ]; then echo "DRY  would create $DST from $SRC"; exit 0; fi
cp "$SRC" "$DST"; echo "Created $DST. Edit it, export the referenced environment variables, then run:"
echo "  python3 $HERE/scripts/setup/load_config.py $DST"
grep -qx 'qa.project.yaml' "$TARGET/.gitignore" 2>/dev/null || echo "Reminder: add qa.project.yaml and your output directories to the project's .gitignore."
