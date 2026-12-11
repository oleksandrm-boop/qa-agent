---
name: android-device-testing
description: Run functional checks of an Android app on a real device or emulator using adb helpers, logcat/screenrecord evidence and optional Appium UiAutomator2. Use when asked to test, smoke-check or reproduce something in the Android app.
---

# Android device testing

## Purpose
Execute test flows on Android hardware or an emulator, capturing screenshots, recordings and crash logs as evidence.

## When to use
A story, bug or retest needs verification on Android. Prefer a real device when available; use an
emulator as fallback and say which was used.

## Required inputs
- `APP_PACKAGE`, the build (APK path or already installed version), target (`ANDROID_SERIAL` or `AVD_NAME`).
- Flows with expected results and their source; account alias; environment (non-production).

## Dependencies
Android SDK platform-tools (`ANDROID_HOME`), optional emulator + AVD, optional `appium` with
`uiautomator2`, optional `scrcpy`. Scripts: `scripts/android/android_status.sh`,
`adb_helpers.sh`, `emulator_start.sh`; template `templates/appium-android-caps.json`.

## Supported platforms
Linux, macOS and Windows hosts where adb runs (scripts are bash: Linux/macOS, or WSL). Android 8+ typical.

## Workflow
1. Load project config; export `ANDROID_HOME`, `ANDROID_SERIAL`, `APP_PACKAGE`, `QA_EVIDENCE_DIR`.
2. `android_status.sh`: confirm exactly one target in `device` state and the app presence. Do not touch other attached devices. If only an emulator is needed, `emulator_start.sh` (dry-run first, then `--run` once approved).
3. Install the build with `adb_helpers.sh install <apk>` if requested (state it in the report).
4. Start evidence capture: `logcat-start <flow>`; `record-start <flow>` for flows worth a recording.
5. Run the flow manually through `launch`, `deeplink`, `grant`/`revoke`, `network offline|online`, or an Appium session built from the caps template. Take `screenshot` after each meaningful state.
6. `clear-data` only with explicit approval and `--yes`; record that data was wiped.
7. Stop capture (`record-stop`, `logcat-stop`) and run `crashes <log>`; any hit is evidence for a defect, not automatically the cause.
8. Restore state: network online, permissions as at start, force-stop app.
9. Fill `templates/mobile-test-session.md`; classify each flow using the result vocabulary.

## Output format
Filled session template, evidence files (`<timestamp>-<name>.png|mp4|log`) in the evidence directory,
crash-filter output, defect drafts, counts. Observed vs assumed separated.

## Restrictions
Non-production only. No production writes. Do not uninstall apps, wipe data or change global device
settings without approval. Credentials only through env/secret store. Recordings stay local. Integrations read-only by default. Never report a flow PASSED that was not run.

## Example prompt
"On the Android emulator, verify PROJ-210 (offline banner) in acme-mobile against qa. Capture logcat and a recording; report only."

## Known limitations
Not verified on a new machine. `screenrecord` caps at 180 s, `svc` network toggling can be blocked on
some OEM builds, crash filtering is textual, and permission dialog wording varies by vendor.
