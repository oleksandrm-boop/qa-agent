# Android device and emulator testing: setup and troubleshooting

Scripts were syntax-checked and exercised in dry-run mode only; running against a device or
emulator is **not verified on a new machine**.

## Prerequisites
Android SDK command-line and platform-tools (`ANDROID_HOME`), optionally the emulator package and
an AVD, Node + `appium` with the `uiautomator2` driver for scripted sessions, `scrcpy` for mirroring/recording.

## Configuration (environment)
`ANDROID_HOME`, `ANDROID_SERIAL` (required whenever more than one device is attached), `APP_PACKAGE`,
`AVD_NAME`, `APPIUM_PORT` (default 4723), `QA_EVIDENCE_DIR` (default `evidence/android`).

## Scripts
- `scripts/android/android_status.sh`: SDK, adb, devices, AVDs, Appium, scrcpy; read-only.
- `scripts/android/adb_helpers.sh`: install, launch, stop, clear-data (needs `--yes`), grant/revoke,
  screenshot, screenrecord start/stop/pull, logcat capture and crash filtering, offline/online
  toggle through `svc`, deep links. `--dry-run` prints state-changing commands.
- `scripts/android/emulator_start.sh`: prints the emulator command; `--run` starts it.
- `templates/appium-android-caps.json`: UiAutomator2 capability template.

## Recording
- `adb shell screenrecord` is capped at 180 s per file (the helper sets that limit) and has no audio.
  Chain recordings for longer flows.
- `scrcpy --record=out.mp4` records the mirrored screen on the host without the cap; add
  `--no-audio` if the device does not support audio capture. Use `--serial "$ANDROID_SERIAL"`.
  Keep recordings local.

## Network toggling
`svc wifi|data` works on most debuggable/emulator images; some vendor builds restrict it. On those,
use airplane-mode toggles through the UI, or the emulator console (`adb emu network ...`).

## Troubleshooting
| Symptom | Action |
| --- | --- |
| `unauthorized` in `adb devices` | Accept the RSA prompt on the device; `adb kill-server` |
| `offline` | Replug, `adb reconnect` |
| `more than one device` | Set `ANDROID_SERIAL` |
| Emulator very slow | Check hardware acceleration (KVM) and use `--headless` |
| `pm grant` fails | Permission is not declared or not runtime-grantable |
| screenrecord file unplayable | Stop with SIGINT (`record-stop` does) and wait before pulling |

## Limitations
OEM skins differ for permission dialogs and settings. Crash filtering is a text grep over logcat,
not a symbolicated report.
