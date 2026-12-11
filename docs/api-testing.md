# API testing

The `api-testing` skill and the `api-qa` agent test REST APIs against their contract. This page covers setup, helper scripts, and troubleshooting.

## Setup
1. Point `QA_PROJECT_CONFIG` at your project file (default `./qa.project.yaml`). The scripts read `default_environment` and `environments.<name>.api_base_url`.
2. Export credentials as environment variables and reference them by name (for example `API_TOKEN_QA_USER`). Never put token values in files.
3. Optional: `pip install pyyaml` to read YAML config and specs from the helper scripts.

## Helper scripts
- `scripts/api/openapi_summary.py <spec> [--format md|json] [--only-unauthenticated]`: lists endpoints, declared auth, path and query parameters, bodies, documented response codes. JSON specs work with the standard library; `.yaml`/`.yml` needs PyYAML. It never calls the API.
- `scripts/api/api_smoke.sh --path /health --path /items=401 [--env qa] [--token-env VAR] [--dry-run]`: sends GET (also HEAD/OPTIONS) and compares status codes (`PATH=STATUS` for an exact expectation, otherwise any 2xx). The token is read from the named variable and passed to curl through a mode-600 temporary header file, never printed. Exit 0 = all matched, 1 = failure, 2 = refusal or usage error.

### Safety guards in `api_smoke.sh`
- Non-read methods are refused unless `--allow-mutations`.
- Targets flagged production are always refused: environment named prod/production/live, `production: true` on the environment entry, host listed in `QA_PRODUCTION_HOSTS` (comma separated) or in `production_restrictions.hosts` of the config.
- Base URL is taken from `--base-url`, then `QA_API_BASE_URL`, then the config.

## Writing a check list
Put one `PATH[=STATUS]` per line in a file and pass `--paths-file`. Lines may carry `#` comments.

## Troubleshooting
- "environment ... not found in config": the name given by `--env` is not a key of `environments`.
- "PyYAML not installed": install it or pass `--base-url`.
- Many 401s: token variable is empty or expired; the script reports an empty variable explicitly.
- `MISMATCH` on a protected route is expected when you assert `=401` and the token is absent; use that to test auth.

## Limitations
- Status codes only; schema validation, RBAC matrices and pagination logic are done by the agent following the skill, using curl, Playwright request contexts or in-page fetch.
- Verified here against a local throwaway HTTP server and synthetic specs, not a real API.
