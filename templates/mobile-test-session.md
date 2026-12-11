# Mobile test session: <PROJ-123> / <build or version>

Copy per session. Fill observed facts only; mark anything not executed as NOT TESTED.

## 1. Session header
| Field | Value |
| --- | --- |
| Date / tester | |
| Platform | ios / android |
| Device (model, OS version) | |
| App id (bundle id / package) | `com.example.app` |
| Build (version, source, install method) | |
| Environment | qa (non-production) |
| Backend base URL | `https://api.qa.example.test` |
| Account alias(es) | `<alias>` (credentials come from env / secret store, never written here) |
| Preflight result | ok / failures: |

## 2. Preconditions and test data
- Data created for this session (prefix `QA-`):
- Permissions state at start (granted / not asked / denied):
- Network state at start:

## 3. Flow checklist
Result vocabulary: PASSED, FAILED, REPRODUCED, NOT REPRODUCED, NEEDS RETEST, BLOCKED, NOT TESTED, PARTIALLY IMPLEMENTED, REQUIREMENT AMBIGUITY.

| # | Flow / step | Expected (source of expectation) | Observed | Result | Evidence |
| --- | --- | --- | --- | --- | --- |
| 1 | Cold start and first screen | | | | |
| 2 | Sign-in / sign-out | | | | |
| 3 | Native permission prompts (allow / deny / later change in Settings) | | | | |
| 4 | Primary happy path of the story | | | | |
| 5 | Validation and error states | | | | |
| 6 | Offline / network loss and recovery | | | | |
| 7 | Background and foreground, app kill and relaunch | | | | |
| 8 | Deep link / push entry points | | | | |
| 9 | Rotation, text size, dark mode (if in scope) | | | | |
| 10 | Upgrade install over previous build (if in scope) | | | | |

Expected results come from requirements, not from what the app currently does. If they conflict, record REQUIREMENT AMBIGUITY.

## 4. Observations vs assumptions
- Observed:
- Assumed (not verified):

## 5. Defects
| ID | Title | Steps | Expected | Actual | Evidence | Severity |
| --- | --- | --- | --- | --- | --- | --- |

## 6. Cleanup
- [ ] `QA-` data removed or listed for the owner
- [ ] Permissions / network state restored
- [ ] Recordings kept local, not uploaded
- [ ] Appium session closed, logcat / screenrecord stopped

## 7. Summary
Counts per result, blockers, what needs a retest.
