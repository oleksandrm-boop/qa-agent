# Troubleshooting

Platform-specific tables live in [ios-setup.md](ios-setup.md#11-recovery-and-manual-intervention), [android-setup.md](android-setup.md), [web-setup.md](web-setup.md), [demo-recording.md](demo-recording.md) and [mcp-integrations.md](mcp-integrations.md). The most common issues are collected here.

## Setup and config
| Symptom | Cause / action |
| --- | --- |
| `config not found: qa.project.yaml` | Set `QA_PROJECT_CONFIG` or run `init_project.sh` |
| `PyYAML is required for YAML configs` | `pip install pyyaml`, or use a `.json` config |
| `literal secret-looking value at ...` | Replace the value with an environment variable name |
| `default_environment ... production` | Point `default_environment` at a non-production environment |
| Skills or agents not visible in Claude Code | Run `install.sh` for the project (or `--scope user`); check `.claude/` links |
| `doctor.sh` WARN lines | Optional tools missing (scrcpy, openpyxl, gitleaks); install only what you need |

## iOS: lock held by nobody (inherited lock fd)
Symptom: preflight reports another process holds the lock although none is running. Cause: a long-lived child (Appium) started by the script inherited the lock file descriptor, so the lock outlives the script. Fix: start children with the fd closed (`qa_spawn_detached` in `scripts/ios/lib/lock.sh`) or scope the lock to a subshell (`qa_with_lock`). Proof: `bash tests/test_preflight_lock.sh` reproduces the pitfall and shows the fix. Recovery: `bash scripts/ios/cleanup.sh --dry-run`, then without `--dry-run`; `--kill-appium` only stops the Appium it recorded. Details: [ios-setup.md](ios-setup.md#8-the-lock-fd-inheritance-bug-and-the-fix).

## iOS: other
Session create times out (WDA signature expired or not trusted), tunnel not answering (iOS 17+), Developer Mode off, disk image missing after reboot: use the table in [ios-setup.md](ios-setup.md). Passcode, Apple ID and 2FA prompts are human-only; report BLOCKED. Appium and `pymobiledevice3` flags drift between versions: confirm with `--help`.

## Web: Playwright browser and ffmpeg mismatch
- `browserType.launch: Executable doesn't exist ... chrome-headless-shell`: the installed Playwright package expects a browser build that is not in the cache (cache and package versions differ). Run `npx playwright install chromium` in `scripts/web`, or set `QA_CHROMIUM_PATH` to any Chrome/Chromium (`--chromium-path` also works). The framework's example run was verified this way.
- Empty `video/` folder or a "no file was produced" warning: the cached Playwright ffmpeg build does not match the Playwright version. Run `npx playwright install ffmpeg`.
- `credential variable ... is not set`: export the variable named in `test_accounts`; the message never prints a value.
- `no web URL for app`: add `environments.<env>.web_urls.<app>` or pass `--base-url`.

## HTTP clients blocked by a CDN or WAF
Plain HTTP clients (curl, scripts, simple fetchers) are sometimes answered with a challenge page or a 403 by a Cloudflare-style bot-protection layer even though a browser works. Treat this as BLOCKED, not FAILED: state the status and that a challenge page was returned. Options: ask the environment owner for an allow-listed header, IP or token for QA traffic, or use the browser runner for that check. Never try to bypass bot protection or CAPTCHAs.

## Android
`unauthorized` (accept the RSA prompt), `offline` (replug, `adb reconnect`), `more than one device` (set `ANDROID_SERIAL`), black recording (secure screen), unplayable recording (stop with SIGINT and wait before pulling). Table: [android-setup.md](android-setup.md).

## Video
`Unknown encoder libx264` or missing filters: use an ffmpeg build with libx264, libass and libfreetype. Tofu boxes in captions: set `QA_FONT`. Table: [demo-recording.md](demo-recording.md).

## Reporting
`xlsx` needs openpyxl (`pip install -r scripts/reporting/requirements.txt`, preferably in a venv); md, csv and json work without it. Validation warnings (PASSED without evidence, FAILED without defect, BLOCKED without blocker) are advice to fix the data, not script errors.

## MCP integrations
Server "failed": a missing or empty environment variable; start Claude Code from a shell where it is exported. Tools missing: role or toolset restrictions, or re-authorize with `/mcp`. Duplicate servers under two names: remove one. See [mcp-integrations.md](mcp-integrations.md).
