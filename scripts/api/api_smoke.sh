#!/usr/bin/env bash
# Read-only API smoke checks. See --help.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: api_smoke.sh [options] --path PATH[=STATUS] [--path ...]

Sends read-only requests (GET by default) and checks the HTTP status.

Target resolution (first match wins):
  --base-url URL            explicit base URL
  env QA_API_BASE_URL       base URL from the environment
  --config FILE / env QA_PROJECT_CONFIG (default ./qa.project.yaml)
                            environments.<env>.api_base_url, <env> from --env or
                            default_environment. Needs python3 + PyYAML.

Options:
  --env NAME                environment name in the config
  --path PATH[=STATUS]      path to request; STATUS = exact expected code (default: any 2xx)
  --paths-file FILE         one PATH[=STATUS] per line, '#' comments allowed
  --token-env VAR           name of an env var holding a bearer token (value never printed)
  --header 'Name: value'    extra header (repeatable); do not put secrets here
  --method M                GET (default), HEAD or OPTIONS; anything else needs --allow-mutations
  --allow-mutations         permit non-read methods (never on a production-flagged host)
  --timeout SECONDS         per-request timeout (default 15)
  --dry-run                 print the requests that would be sent, send nothing
  -h, --help                this help

Production guard: refuses when the environment name is prod/production/live, the
config entry has production: true, the host is listed in env QA_PRODUCTION_HOSTS
(comma separated), or the config's production_restrictions.hosts lists it.
Exit codes: 0 all checks matched, 1 a check failed, 2 usage/refusal.
USAGE
}

die() { echo "api_smoke: $*" >&2; exit 2; }

base_url="${QA_API_BASE_URL:-}"
config="${QA_PROJECT_CONFIG:-./qa.project.yaml}"
env_name=""; token_env=""; method="GET"; allow_mut=0; dry=0; timeout=15
paths=(); headers=(); config_given=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-url) base_url="${2:?}"; shift 2 ;;
    --config) config="${2:?}"; config_given=1; shift 2 ;;
    --env) env_name="${2:?}"; shift 2 ;;
    --path) paths+=("${2:?}"); shift 2 ;;
    --paths-file)
      [[ -r "${2:?}" ]] || die "cannot read paths file: $2"
      while IFS= read -r line; do
        line="${line%%#*}"; line="${line//[$'\t\r ']/}"
        [[ -n "$line" ]] && paths+=("$line")
      done < "$2"
      shift 2 ;;
    --token-env) token_env="${2:?}"; shift 2 ;;
    --header) headers+=("${2:?}"); shift 2 ;;
    --method) method="$(tr '[:lower:]' '[:upper:]' <<<"${2:?}")"; shift 2 ;;
    --allow-mutations) allow_mut=1; shift ;;
    --timeout) timeout="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
done

[[ ${#paths[@]} -gt 0 ]] || { usage >&2; die "at least one --path is required"; }
command -v curl >/dev/null || die "curl is required"

case "$method" in
  GET|HEAD|OPTIONS) ;;
  *) [[ $allow_mut -eq 1 ]] || die "refusing $method without --allow-mutations (read-only by default)" ;;
esac

production=0
if [[ -z "$base_url" ]]; then
  [[ -r "$config" ]] || die "no base URL: pass --base-url, set QA_API_BASE_URL, or provide a readable config ($config)"
  command -v python3 >/dev/null || die "python3 is required to read the config"
  resolved="$(python3 - "$config" "$env_name" <<'PY'
import sys
try:
    import yaml
except ImportError:
    sys.exit("PyYAML not installed; pass --base-url instead")
cfg = yaml.safe_load(open(sys.argv[1])) or {}
envs = cfg.get("environments") or {}
name = sys.argv[2] or cfg.get("default_environment") or (cfg.get("project") or {}).get("default_environment")
if not name or name not in envs:
    sys.exit(f"environment {name!r} not found in config (known: {', '.join(envs) or 'none'})")
e = envs[name] or {}
url = e.get("api_base_url")
if not url:
    sys.exit(f"environment {name!r} has no api_base_url")
prod = bool(e.get("production") or e.get("is_production")) or name.lower() in ("prod", "production", "live")
hosts = (cfg.get("production_restrictions") or {}).get("hosts") or []
print(url); print(1 if prod else 0); print(",".join(hosts))
PY
  )" || die "could not resolve base URL from $config"
  base_url="$(sed -n 1p <<<"$resolved")"
  [[ "$(sed -n 2p <<<"$resolved")" == "1" ]] && production=1
  cfg_hosts="$(sed -n 3p <<<"$resolved")"
else
  cfg_hosts=""
  [[ $config_given -eq 1 ]] && echo "api_smoke: --base-url given, --config ignored for URL" >&2
fi

base_url="${base_url%/}"
host="${base_url#*://}"; host="${host%%/*}"; host="${host%%:*}"
all_hosts="${QA_PRODUCTION_HOSTS:-},${cfg_hosts}"
for h in ${all_hosts//,/ }; do
  [[ "$host" == "$h" ]] && production=1
done
if [[ $production -eq 1 ]]; then
  die "refusing to run: target ($host) is flagged as production. Use a QA/staging environment."
fi

auth_file=""
cleanup() { [[ -n "$auth_file" ]] && rm -f "$auth_file"; return 0; }
trap cleanup EXIT
if [[ -n "$token_env" ]]; then
  token="${!token_env:-}"
  [[ -n "$token" ]] || die "env var $token_env is empty or unset"
  auth_file="$(mktemp)"; chmod 600 "$auth_file"
  printf 'Authorization: Bearer %s\n' "$token" > "$auth_file"
  unset token
fi

echo "target: $base_url  method: $method  checks: ${#paths[@]}"
fail=0
printf '%-8s %-8s %-8s %s\n' RESULT STATUS TIME_S PATH
for spec in "${paths[@]}"; do
  p="${spec%%=*}"; want=""
  [[ "$spec" == *=* ]] && want="${spec#*=}"
  [[ "$p" == /* ]] || p="/$p"
  if [[ $dry -eq 1 ]]; then
    printf '%-8s %-8s %-8s %s\n' DRY-RUN "${want:-2xx}" - "$method $base_url$p"
    continue
  fi
  curl_args=(-sS -o /dev/null --max-time "$timeout" -X "$method" -w '%{http_code} %{time_total}')
  [[ -n "$auth_file" ]] && curl_args+=(-H "@$auth_file")
  for h in "${headers[@]:-}"; do [[ -n "$h" ]] && curl_args+=(-H "$h"); done
  [[ "$method" == "HEAD" ]] && curl_args+=(-I)
  if out="$(curl "${curl_args[@]}" "$base_url$p" 2>&1)"; then
    code="${out%% *}"; t="${out##* }"
  else
    printf '%-8s %-8s %-8s %s  (%s)\n' ERROR - - "$p" "${out//$'\n'/ }"; fail=1; continue
  fi
  ok=0
  if [[ -n "$want" ]]; then [[ "$code" == "$want" ]] && ok=1; else [[ "$code" =~ ^2[0-9][0-9]$ ]] && ok=1; fi
  if [[ $ok -eq 1 ]]; then res=OK; else res=MISMATCH; fail=1; fi
  printf '%-8s %-8s %-8s %s\n' "$res" "$code" "$t" "$p${want:+ (expected $want)}"
done
exit $fail
