---
name: ios-device-testing
description: Run functional checks of an iOS app on a real iPhone from a Linux host via Appium XCUITest and WebDriverAgent, with preflight, evidence capture and recovery. Use when asked to test, smoke-check or look at an app on iOS or the iPhone.
---

# iOS device testing

## Purpose
Execute and document functional test flows on a physical iPhone, producing evidence-backed results
without guessing at device state.

## When to use
A story, bug or smoke check must be verified on iOS hardware. Not for simulators (macOS only) and not
for web apps (use the browser skills).

## Required inputs
- Target app id (`IOS_QA_BUNDLE_ID`) and the build to test (from `apps[]` in the project config at `QA_PROJECT_CONFIG`).
- Flows and expected results with their source (ticket, spec, design).
- Account alias(es); credentials come from env or secret store references in the config. Never ask for them in files.
- Environment: non-production only (`production_restrictions.allow_writes: false`).

## Dependencies
`libimobiledevice` tools, `usbmuxd`, `pymobiledevice3`, Node `appium` + `xcuitest` driver, Python 3,
`flock`. WDA signed by the user's own assets (see `docs/ios-setup.md`). Scripts: `scripts/ios/preflight.sh`,
`scripts/ios/cleanup.sh`, `scripts/ios/appium_session.py`, `scripts/ios/lib/lock.sh`.

## Supported platforms
Linux host (primary), physical iPhone iOS 16+ (tunnel needed for 17+). Other hosts: not covered.

## Workflow
1. Load config; export `IOS_QA_*`, `WDA_BUNDLE_ID`, `APPIUM_PORT`, `QA_EVIDENCE_DIR`. Confirm the target is non-production.
2. Run `${QA_AGENT_HOME:-.}/scripts/ios/preflight.sh --start-appium`. Treat each FAIL as a blocker to resolve with the manual-intervention table in `docs/ios-setup.md`; do not skip checks. If it reports a busy lock, run `cleanup.sh --dry-run` first.
3. Optionally run with `--deep` to prove a session can be created.
4. Copy `templates/mobile-test-session.md` into the reports directory and fill the header.
5. `appium_session.py create`; take a baseline screenshot and `source`.
6. For each flow: perform steps (`tap --id|--predicate`, `type`, `swipe`), screenshot after every meaningful state, save `source` when locating elements. Prefer accessibility ids; fall back to iOS predicates.
7. Native permission dialogs: read with `alert text`, then `accept` or `dismiss` deliberately and record which. A passcode, Apple ID or 2FA prompt is a human-only stop (BLOCKED).
8. Compare observed against expected; classify with the result vocabulary. Never mark an unexecuted step PASSED.
9. On failure: capture screenshot + source, retry once from a clean state to separate flakiness, then record steps to reproduce.
10. `appium_session.py close`; remove `QA-` data created; summarize.

## Output format
Filled session template (flows table with observed/expected/result/evidence), evidence files named
`<timestamp>-<name>.png|xml` in the evidence directory, defect drafts, a short summary with counts.
Observed results and assumptions are listed separately.

## Restrictions
- Non-production only; no production writes; credentials only through env/secret store.
- Do not install or enable services (tunnel unit is a template for the user); do not install apps or reset device privacy settings without explicit approval.
- Do not sign, build or distribute WDA; ask the user for their signing assets.
- Integrations (Linear, QA Sphere, GitHub) read-only unless config `mode: write` and the user approves the exact action. Recordings stay local.
- Never claim a device run succeeded without the evidence.

## Example prompt
"Smoke-test the checkout flow of acme-mobile on the connected iPhone against the qa environment; stories PROJ-123 and PROJ-130. Report only."

## Known limitations
Hardware-dependent steps are not verified on a new machine. WDA signatures expire (check
`IOS_QA_WDA_EXPIRES`). System UI outside the app (Settings, share sheets) is reachable only
through limited XCUITest queries. Push notification delivery needs a real push path and is
not scripted here. Appium and `pymobiledevice3` CLI syntax drift; confirm flags with `--help`.
