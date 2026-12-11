---
name: web-testing
description: Run and record functional web-app QA checks with Playwright from JSON scenarios driven by the project config (multi-app, multi-role, evidence capture). Use when a story, bug or regression needs browser verification on a non-production environment.
---

# web-testing

## Purpose
Verify web application behaviour in a real browser and produce reproducible evidence (screenshots, optional video, trace, console and network summaries, a machine-readable result). Scenarios are data (JSON), so the same run can be repeated for retests and shared without code changes.

## When to use
- A story, acceptance criterion or bug needs a browser check (login, forms, navigation, role-based visibility, cross-app flows).
- A retest of a fixed bug on the same steps as the original report.
- Collecting evidence for a test report or a demo clip (see `demo-recording`).
- Not for pure API checks (use the API skills) and not for native mobile apps.

## Required inputs
- Project config (`QA_PROJECT_CONFIG`, default `./qa.project.yaml`; the runner reads JSON directly, YAML needs the `yaml` package or `yaml_to_json.cjs`).
- Environment name (defaults to `default_environment`), app name, role alias.
- The expected behaviour, taken from the requirement/acceptance criteria (the contract), not from what the app currently does.
- Credentials as environment variables referenced by `test_accounts` (never typed into chat logs or files).

## Dependencies
- Node 18+ and npm; `cd scripts/web && npm install` then `npx playwright install chromium` (and `npx playwright install ffmpeg` if you want video).
- A Chromium binary: the Playwright-managed one, or any Chrome/Chromium via `QA_CHROMIUM_PATH`.
- Optional: `ffmpeg` for post-processing evidence (see `video-instructions`).

## Supported platforms
Web (desktop viewport, mobile viewport emulation through `viewport` in the scenario). Linux, macOS, Windows (paths in docs use Linux syntax). Headless by default; `--headed` to watch.

## Workflow
1. Read the requirement and write down expected results per step (design and execution stay separate).
2. Confirm the target: resolve `environment -> web_urls[app]` from the config and check it is not production. Production is refused unless the scenario is read-only and `--allow-production` is passed.
3. Check credentials exist: names come from `test_accounts` (or `QA_<ROLE>_USERNAME/PASSWORD`); if a variable is missing, report BLOCKED for that role and ask the user. Never invent or guess credentials.
4. Write the scenario JSON (see `docs/web-setup.md` for the step reference): `goto`, `fill`, `click`, `expect`, `screenshot`, etc. Use `{{cred:username}}`, `{{cred:password}}` or `{{env:VAR}}` for secrets, `testid:<id>` for `data-testid` selectors.
5. Dry-run first: `node scripts/web/run_scenario.cjs --scenario <file> --dry-run` validates the scenario and placeholders without a browser.
6. Run it. Reuse a login with `storage_state.save` once and `storage_state.use` afterwards to avoid logging in per scenario.
7. Read `result.json` and the evidence folder. Failed steps include a `NN-FAILED.png`; remaining steps are NOT TESTED.
8. For multi-app or multi-role checks run one scenario per (app, role) and compare results; do not share storage state across roles.
9. Judge results against the expected behaviour: PASSED only when every expectation passed; a failed `expect` is FAILED (check whether the scenario or the product is wrong before reporting); an environment problem (timeout on goto, 5xx) is BLOCKED, not FAILED.
10. Report observations separately from assumptions, list evidence paths, and clean up created test data (prefix `QA-`).

## Output format
Evidence folder `<output_dirs.evidence>/<scenario>-<timestamp>/` containing `result.json` (per-step status, counts, video path), screenshots, `console.json`, optional `network.json` (method, URL without query, status only), `trace.zip`, `video/*.webm`. Summary in chat:

```
Result: FAILED (1 of 7 steps failed, 0 not tested)
Env/app/role: qa / acme-web / member
Failed step 5: expect #welcome contains "Welcome" -> element not found
Evidence: <path to result.json>, 05-FAILED.png
```
Use the result vocabulary PASSED, FAILED, BLOCKED, NOT TESTED, REPRODUCED, NOT REPRODUCED, NEEDS RETEST.

## Restrictions
- Non-production only; read-only scenarios for anything production-like.
- No credentials in scenarios, evidence, logs or chat; the runner masks values resolved from environment variables but video and screenshots show what is on screen, so review them.
- No source-code edits, commits or uploads of evidence; evidence stays local.
- Never mark a step passed that did not run; never alter expectations to make a test pass.
- Do not bypass CAPTCHAs, rate limits or bot protection; report BLOCKED instead.

## Example prompt
"Run the login scenario for app acme-web as role member on qa, with video and trace, and tell me which acceptance criteria it covers."

## Known limitations
- Single page per scenario (popups and multiple tabs are not modelled yet).
- Selectors are Playwright selectors; no automatic self-healing.
- Playwright video needs the Playwright-matched ffmpeg; a stale browser cache can yield an empty video (the runner warns). Run `npx playwright install ffmpeg`.
- Network capture records metadata only, not bodies or headers, by design.
- Verified on Linux only; not verified on a new machine until `docs/web-setup.md` steps are repeated there.
