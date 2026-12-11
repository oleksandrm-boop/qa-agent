#!/usr/bin/env bash
# Initial smoke check of the framework itself (no device, no network, no credentials needed).
# Verifies: skills/agents have valid frontmatter, scripts parse, example configs validate.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; fail=0
ok(){ echo "OK    $*"; }; bad(){ echo "FAIL  $*"; fail=1; }
for f in "$HERE"/.claude/skills/*/SKILL.md; do d=$(basename "$(dirname "$f")")
  head -1 "$f" | grep -q '^---$' && grep -q "^name: $d\$" "$f" && grep -q '^description:' "$f" && ok "skill $d" || bad "skill $d frontmatter"; done
for f in "$HERE"/.claude/agents/*.md; do n=$(basename "$f" .md)
  head -1 "$f" | grep -q '^---$' && grep -q "^name: $n\$" "$f" && grep -q '^description:' "$f" && ok "agent $n" || bad "agent $n frontmatter"; done
for f in $(find "$HERE/scripts" "$HERE/tests" -name '*.sh' -not -path '*/node_modules/*' 2>/dev/null); do bash -n "$f" && ok "bash -n ${f#$HERE/}" || bad "syntax ${f#$HERE/}"; done
for f in $(find "$HERE/scripts" -name '*.py' -not -path '*/node_modules/*' 2>/dev/null); do python3 -m py_compile "$f" && ok "py_compile ${f#$HERE/}" || bad "syntax ${f#$HERE/}"; done
find "$HERE" -name __pycache__ -type d -prune -exec rm -rf {} + 2>/dev/null
for c in "$HERE"/examples/configs/*.yaml "$HERE"/templates/project-config.example.yaml; do python3 "$HERE/scripts/setup/load_config.py" "$c" >/dev/null && ok "config ${c#$HERE/}" || bad "config ${c#$HERE/}"; done
[ $fail = 0 ] && echo "SMOKE PASS" || { echo "SMOKE FAIL"; exit 1; }
