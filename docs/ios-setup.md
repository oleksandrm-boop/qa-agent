# iOS physical device testing: setup and troubleshooting

Primary host: Linux, driving a real iPhone over USB with Appium (XCUITest) and WebDriverAgent (WDA).
Status of this document: the scripts were syntax-checked and the lock regression test was run;
the device-facing steps are **not verified on a new machine**. Verify each tool's flags against the
versions you install; Apple tooling and `pymobiledevice3` change between releases.

## 1. What you must bring yourself
- An Apple developer account, signing certificate and provisioning profile able to sign WDA.
- Your own WDA source or build. This repository ships **no** signed packages, certificates,
  profiles or WDA binaries and never will.
- The app under test installed on the device (internal build, TestFlight, or your own signed build).

## 2. Host prerequisites
`libimobiledevice` tools (`idevice_id`, `idevicepair`, `ideviceinfo`, `ideviceinstaller`), `usbmuxd`,
`pymobiledevice3` (iOS 17+ tunnel and disk image), Node + `appium` with the `xcuitest` driver,
Python 3, `curl`, `flock` (util-linux).

## 3. Device side
1. Connect by USB, unlock, tap Trust.
2. Enable Developer Mode (Settings > Privacy & Security > Developer Mode, reboot, confirm).
3. Keep Auto-Lock long enough for a session; disable it for long runs if policy allows.

## 4. RemoteXPC tunnel (iOS 17+)
A privileged tunnel daemon lets Appium reach developer services. A unit template is in
`config/ios-tunnel.service.template` (placeholders only). Copy, review, install it yourself as a
user or system unit. **Nothing in this repository installs or enables services.**
`scripts/ios/preflight.sh` only reports `systemctl is-active` for `TUNNEL_UNIT` and probes `TUNNEL_URL`.

## 5. WDA signing guidance
1. Open your WDA project, set your team, a unique bundle id (`WDA_BUNDLE_ID`), and your profile.
2. Build and install the runner on the device with your tooling.
3. Free provisioning profiles expire in about 7 days; paid ones in up to a year. Record the date in
   `IOS_QA_WDA_EXPIRES`; preflight warns at 2 days and fails after expiry.
4. On first run the device may require trusting the developer profile in Settings > General > VPN & Device Management.

## 6. Configuration
See `config/ios.env.example`. Variables: `IOS_QA_UDID` (optional with one device), `APPIUM_PORT`,
`IOS_QA_BUNDLE_ID`, `WDA_BUNDLE_ID`, `IOS_QA_WDA_EXPIRES`, `IOS_QA_STATE_DIR`.

## 7. Running
```
scripts/ios/preflight.sh --help
scripts/ios/preflight.sh --start-appium --deep
python3 scripts/ios/appium_session.py create
python3 scripts/ios/appium_session.py screenshot --name home
python3 scripts/ios/appium_session.py close
scripts/ios/cleanup.sh --dry-run
```

## 8. The lock fd-inheritance bug (and the fix)
Symptom: preflight reports "another process holds the lock" although none is running.
Cause: the script opened the lock on fd 8 (`exec 8>file; flock 8`). A background Appium started by
that script inherited fd 8; the lock persists as long as Appium lives.
Fix: start long-lived children with the fd closed (`cmd 8>&-`, wrapped in `qa_spawn_detached` in
`scripts/ios/lib/lock.sh`) or scope the lock to a subshell (`qa_with_lock`).
Proof: `tests/test_preflight_lock.sh` reproduces the bug with a naive `sleep` child, then shows the
fix releases the lock while the child still runs. Recovery without the fix: `scripts/ios/cleanup.sh`.

## 9. Native permission dialogs
Alerts live outside the app's accessibility tree. Use `appium_session.py alert text|accept|dismiss`,
or the `autoAcceptAlerts` / `autoDismissAlerts` capability via `IOS_QA_EXTRA_CAPS` when a test must
not stop on them (that hides the prompt; do not use it when the prompt itself is under test).
To retest first-run prompts, remove the app and reinstall, or reset in Settings > General >
Transfer or Reset iPhone > Reset Location & Privacy (this affects every app: confirm first).

## 10. TestFlight notes
- Install and update through the TestFlight app on the device; builds expire after 90 days.
- A TestFlight build ships Apple-signed; WDA still needs your own signing.
- The update prompt or a "What to test" screen can appear on first launch: dismiss it and record it.
- Do not report crashes from TestFlight feedback as automated evidence; capture your own logs.

## 11. Recovery and manual intervention
| Symptom | Likely cause | Action |
| --- | --- | --- |
| Device missing in `idevice_id -l` | Cable, locked, trust revoked, usbmuxd down | Replug, unlock, re-Trust, `systemctl status usbmuxd` |
| Pairing invalid | Trust reset | `idevicepair pair` with the phone unlocked |
| Developer Mode off | Reset after restore/update | Re-enable on device (human step) |
| Tunnel not answering | Daemon not running | Start your installed unit; see section 4 |
| Disk image missing | Reboot or iOS update | `pymobiledevice3 mounter auto-mount` |
| Session create times out | WDA not launching, signature expired | Check expiry, reinstall WDA, trust profile |
| Preflight lock busy | fd leak | `cleanup.sh`, section 8 |
| Appium up but stuck | Zombie session | Close the session, `cleanup.sh --kill-appium`, restart |
| Black or unresponsive screen | Device locked | Human unlock; automation cannot enter the passcode |
| Passcode, Apple ID, 2FA prompts | Security boundary | Human only; never script them |

## 12. Limitations
Deep checks need a real device and signing assets. Linux cannot use Xcode tooling; behaviors that
depend on it are not covered here.
