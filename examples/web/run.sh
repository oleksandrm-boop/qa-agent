#!/usr/bin/env bash
# Runs the synthetic example against a local static page. Evidence goes to a temp dir.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
runner="$here/../../scripts/web/run_scenario.cjs"
out="${QA_EXAMPLE_OUT:-$(mktemp -d)}"
export ACME_MEMBER_USERNAME=demo-user ACME_MEMBER_PASSWORD=demo-pass   # synthetic fixture values
export QA_PROJECT_CONFIG="$here/qa.project.example.json"

# Pick a free local port so a busy 8765 never serves the wrong site.
port="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$here/site" >/dev/null 2>&1 &
srv=$!; trap 'kill $srv 2>/dev/null || true' EXIT
sleep 1
export QA_BASE_URL_OVERRIDE="http://127.0.0.1:$port"

node "$runner" --base-url "$QA_BASE_URL_OVERRIDE" --scenario "$here/login.scenario.json" --evidence-dir "$out"
node "$runner" --base-url "$QA_BASE_URL_OVERRIDE" --scenario "$here/reuse-session.scenario.json" --evidence-dir "$out"
# The third scenario is expected to fail (exit 1): it demonstrates failure evidence.
if node "$runner" --base-url "$QA_BASE_URL_OVERRIDE" --scenario "$here/failing.scenario.json" --evidence-dir "$out"; then
  echo "unexpected: failing scenario passed" >&2; exit 1
else echo "failing scenario failed as designed"; fi
echo "evidence: $out"
