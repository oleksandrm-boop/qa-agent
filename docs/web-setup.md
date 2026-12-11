# Web testing setup

The web runner lives in `scripts/web/`. It executes a scenario (JSON) in Chromium through Playwright,
using the project config for URLs, roles and output folders.

## Install
```bash
cd scripts/web
npm install                      # playwright + yaml
npx playwright install chromium  # browser (skip if you use QA_CHROMIUM_PATH)
npx playwright install ffmpeg    # only needed for video capture
```
Alternatively point to an existing Chrome/Chromium: `export QA_CHROMIUM_PATH=/path/to/chrome` (or `--chromium-path`).
`node_modules/` is git-ignored.

## Project config
The runner reads `QA_PROJECT_CONFIG` (else `./qa.project.json|yaml|yml`). JSON is read natively. YAML works if the
`yaml` package is installed (it is a dependency), or convert once:
```bash
node scripts/web/yaml_to_json.cjs qa.project.yaml qa.project.json
```
Fields used by the runner:

| Field | Use |
| --- | --- |
| `default_environment` | environment when none is given |
| `environments.<env>.web_urls.<app>` | base URL for the app |
| `apps[].name`, `apps[].roles` | optional validation of the `--role` |
| `test_accounts.<role>` | `{ "username_env": "VAR", "password_env": "VAR" }` (or a string prefix: `<PREFIX>_USERNAME/_PASSWORD`); fallback `QA_<ROLE>_USERNAME/_PASSWORD` |
| `production_restrictions.allow_writes` | production-like environments are refused unless the scenario is read-only and `--allow-production` is given |
| `output_dirs.evidence` | evidence root (default `./evidence`) |

See `examples/web/qa.project.example.json`.

## Scenario format
```json
{
  "name": "login-and-add-item",
  "app": "acme-web", "role": "member", "env": "qa",
  "viewport": { "width": 1280, "height": 800 },
  "timeout_ms": 10000, "continue_on_failure": false,
  "capture": { "video": false, "trace": false, "screenshots": "on-failure|always|off", "console": true, "network": false },
  "storage_state": { "save": "member-session", "use": "member-session" },
  "vars": { "item": "QA-widget" },
  "steps": [ { "action": "goto", "path": "/login" } ]
}
```
Steps (all accept `label`, `timeout_ms`):

| action | fields |
| --- | --- |
| `goto` | `path` (joined to base URL) or `url` |
| `click`, `hover` | `selector` |
| `fill` | `selector`, `value` |
| `press` | `key`, optional `selector` |
| `select` | `selector`, `value` |
| `wait` | `ms`, or `selector` (+`state`), or `url`, or `state` (load state) |
| `expect` | `selector` with `visible`/`hidden`/`enabled`/`disabled`/`text`/`contains`/`value`/`count`; or `url` / `title` |
| `screenshot` | `name`, optional `full_page` |

Selectors are Playwright selectors (`css`, `text=`, `role=`); `testid:foo` is shorthand for `[data-testid="foo"]`.
Placeholders: `{{env:VAR}}` (environment variable), `{{cred:username|password}}` (from `test_accounts` for the role),
`{{var:name}}` (from `vars`). Unresolved placeholders fail validation before any browser starts.
Values resolved from the environment are masked as `***` in console output and result files. They are not masked
inside screenshots or video; password fields render dots, but review captures before sharing.

## Run
```bash
export QA_PROJECT_CONFIG=./qa.project.json
node scripts/web/run_scenario.cjs --scenario scenarios/login.json --dry-run   # validate only
node scripts/web/run_scenario.cjs --scenario scenarios/login.json --env qa --video --trace
node scripts/web/run_scenario.cjs --help
```
Exit codes: `0` passed, `1` a step failed (remaining steps recorded as NOT TESTED), `2` usage/config error.
Evidence folder: `result.json`, screenshots, `console.json`, `network.json` (method, URL without query, status),
`trace.zip` (open with `npx playwright show-trace`), `video/*.webm`. Saved sessions go to `<evidence>/.storage/` and are
credentials-equivalent: keep that folder out of version control and per-role.

## Example
`examples/web/` holds a synthetic static page and three scenarios (login, saved-session reuse, a deliberate failure):
```bash
examples/web/run.sh        # serves site/ on a free local port, runs all three, prints the evidence dir
```
Set `QA_CHROMIUM_PATH` if Playwright's own browser is not installed.

## Troubleshooting
- "browser executable doesn't exist": run `npx playwright install chromium` or set `QA_CHROMIUM_PATH`.
- Empty `video/` folder or the "no file was produced" warning: the cached Playwright ffmpeg does not match the installed Playwright version; run `npx playwright install ffmpeg`.
- `credential variable ... is not set`: export the variable named in `test_accounts` (the message names the variable, never a value).
- `no web URL for app`: add `environments.<env>.web_urls.<app>` or pass `--base-url`.
- Port busy for the example site: `run.sh` picks a free port automatically.

## Limitations
Single page/tab per scenario, no file upload or dialog steps yet, Chromium only, selectors written by hand.
The runner was exercised on Linux against the synthetic example; real applications and other operating systems have not been verified.
