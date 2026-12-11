# qa-agent

A reusable, project-independent QA agent framework for [Claude Code](https://claude.com/claude-code). It packages a set of Claude Code **skills** (methodology), **subagents** (roles), and **scripts** (deterministic helpers for web, API, Android, iOS, video and reporting) behind one project configuration file. Point it at any product by writing one YAML file; nothing in the framework is tied to a specific company, product or environment.

All examples use a synthetic project called **Acme** (apps `acme-mobile`, `acme-admin`, tickets such as `PROJ-123`, hosts under `*.example.test`).

## Purpose

- Give QA work a repeatable shape: read the requirement, analyze it, plan, execute with evidence, classify honestly, report, clean up.
- Keep the agent safe by default: non-production only, read-only toward trackers and test-management tools, no commits, no source edits, no uploads.
- Keep four things apart that are routinely confused: test **design**, **validation**, **execution** and **result**.

## Architecture

```
user request
    |
qa-orchestrator (agent)  -- reads QA_PROJECT_CONFIG, applies safety defaults
    |
    +-- requirements-analyst   (skills: requirements-analysis, design-validation)
    +-- web-qa                 (skill: web-testing)
    +-- api-qa                 (skill: api-testing)
    +-- ios-qa                 (skill: ios-device-testing)
    +-- android-qa             (skill: android-device-testing)
    +-- regression-qa          (skill: regression-testing)
    +-- demo-video             (skills: demo-recording, video-instructions)
    +-- qa-reporter            (skill: qa-reporting)
            |
            +-- scripts/ (web, api, ios, android, video, reporting, setup) + templates/
```

Details: [docs/architecture.md](docs/architecture.md).

## Platforms and capabilities

| Area | What it does | Mechanism |
| --- | --- | --- |
| Web | JSON-scenario browser checks with screenshots, video, trace, console and network summary | Playwright runner in `scripts/web/` |
| API | OpenAPI inventory, read-only smoke checks, check design for auth, RBAC, schema, pagination | `scripts/api/`, curl |
| Android | Device/emulator status, install, logcat, screenshots, recordings, crash filter | `scripts/android/` (adb), optional Appium |
| iOS | Real iPhone from a Linux host: preflight, session helper, evidence | `scripts/ios/` (Appium XCUITest, WebDriverAgent) |
| Requirements and design | AC decomposition, clarification reports, design-versus-implementation comparison | skills |
| Regression | Risk-based planning, case-quality audit, coverage, validation statuses | skill plus `audit_cases.py` |
| Reporting | md / csv / json / xlsx reports, coverage matrix, results-schema validation | `scripts/reporting/` |
| Video | QA demos, bug repros, client tutorials with captions and chapters | ffmpeg scripts in `scripts/video/` |
| Integrations | Linear, QA Sphere and GitHub through MCP servers or `git` | skills, read-only by default |

## Agents

| Agent | Role |
| --- | --- |
| `qa-orchestrator` | Entry point; plans, delegates, assembles one result |
| `requirements-analyst` | AC and requirements review, clarification report |
| `web-qa` | Browser verification with Playwright scenarios |
| `api-qa` | Read-only API verification against a contract |
| `ios-qa` | Physical iPhone checks from Linux |
| `android-qa` | Android device or emulator checks |
| `regression-qa` | Regression planning, case audit, coverage |
| `demo-video` | Demo and tutorial video production |
| `qa-reporter` | Reports from recorded results |

Full reference: [docs/agents-reference.md](docs/agents-reference.md).

## Skills

`story-testing`, `requirements-analysis`, `design-validation`, `bug-retest`, `regression-testing`, `web-testing`, `api-testing`, `ios-device-testing`, `android-device-testing`, `demo-recording`, `video-instructions`, `qa-reporting`, `linear-integration`, `qasphere-integration`, `github-analysis`.
Full reference: [docs/skills-reference.md](docs/skills-reference.md).

## Integrations

- **Linear** and **QA Sphere**: through MCP servers you configure ([docs/mcp-integrations.md](docs/mcp-integrations.md)). Read-only unless the project config says `mode: write` and you approve the specific action.
- **GitHub**: `git` locally; optional `gh` or a GitHub MCP server for PR metadata.
- **Design sources**: any viewable source (design-tool connector, prototype link, exported images).

## Requirements

| Needed for | Tools |
| --- | --- |
| Core | bash, git, Python 3, Claude Code |
| YAML configs | PyYAML (or use a `.json` config) |
| Web | Node 18+, `npm install` in `scripts/web`, a Chromium (Playwright-managed or `QA_CHROMIUM_PATH`) |
| Video | ffmpeg and ffprobe with libx264, libass, libfreetype |
| Android | Android SDK platform-tools, optional emulator, optional Appium + uiautomator2, optional scrcpy |
| iOS | libimobiledevice, usbmuxd, pymobiledevice3, Appium + xcuitest, flock, your own signed WebDriverAgent |
| xlsx reports | openpyxl (`scripts/reporting/requirements.txt`) |

`bash scripts/setup/doctor.sh` reports what is present on your machine.

## Quick start

```bash
export QA_AGENT_HOME="$PWD"
bash scripts/setup/doctor.sh                 # what is installed
bash scripts/setup/smoke.sh                  # framework self-check, no device or network
bash scripts/setup/install.sh --scope project --target /path/to/your/project --dry-run
bash scripts/setup/init_project.sh --target /path/to/your/project --example web-only --dry-run
```

Then edit the generated `qa.project.yaml`, export credential variables, and start Claude Code in your project. See [docs/quick-start.md](docs/quick-start.md) and [docs/getting-started.md](docs/getting-started.md).

## Configuring a new project

Copy `templates/project-config.example.yaml` (or an example from `examples/configs/`) to `qa.project.yaml`, set `QA_PROJECT_CONFIG` if it lives elsewhere, and validate it with `python3 scripts/setup/load_config.py qa.project.yaml`. Credentials are **references to environment variable names only**; literal secrets are rejected by the validator. Step by step: [docs/new-project-setup.md](docs/new-project-setup.md).

## Running a QA task

Ask the orchestrator in plain language: "Use qa-orchestrator: test PROJ-123 in the qa environment on web and API; analyze the AC first; no tracker writes." It loads config, runs requirements analysis, builds a checklist, delegates execution per platform, reviews evidence, drafts bugs and writes a report. More prompts: [examples/prompts.md](examples/prompts.md).

## Regression

`regression-qa` plans smoke, targeted and full sets by risk, audits a case export with `scripts/reporting/audit_cases.py`, assigns validation statuses and prepares run reports. Documented, validated, executed and passed are separate states. See [docs/regression-testing.md](docs/regression-testing.md).

## Retest

`bug-retest` reads the bug, confirms the fix is in the deployed build, repeats the original steps, checks neighbours, classifies the cause (product, test data, environment, requirement) and drafts a retest report. See [docs/bug-retesting.md](docs/bug-retesting.md).

## Recording and instructional videos

`demo-recording` produces honest demos (a failed step is a result, never cut away). `video-instructions` produces end-user tutorials with chapters, step captions, a title and an outro. `scripts/video/build_video.py` assembles a video from a JSON spec. Recordings stay local. See [docs/demo-recording.md](docs/demo-recording.md) and [docs/video-tutorials.md](docs/video-tutorials.md).

## Reports

`validate_results_schema.py` then `build_report.py` then `coverage_matrix.py` turn a results JSON into md, csv, json and xlsx. Statistics come only from recorded data; a case without a status counts as NOT TESTED. See [docs/qa-reporting.md](docs/qa-reporting.md).

## Security

Non-production by default, read-only integrations, per-action approval for any write, credentials by reference only, sensitive-data checks before sharing evidence, cleanup of prefixed test data. Details: [docs/security.md](docs/security.md) and [docs/SECURITY-AUDIT.md](docs/SECURITY-AUDIT.md).

## Verified vs not verified

"Verified" means it was run on a Linux host with synthetic data. It does not imply it works against your product.

| Area | Status | Notes |
| --- | --- | --- |
| iOS lock fd-inheritance regression test (`tests/test_preflight_lock.sh`) | Verified | Three scenarios pass; uses only a harmless `sleep` child |
| Reporting pipeline (validate, build md/csv, coverage, case audit) | Verified | Synthetic results and case export; xlsx needs openpyxl (not installed on the verification machine) |
| Web runner with the example site | Verified | Passing and intentionally failing scenarios; needed `QA_CHROMIUM_PATH` on the verification machine (see troubleshooting) |
| Video scripts (ffmpeg) | Verified | Synthetic media only, ffmpeg 6.1 |
| Config validation (`load_config.py`) and example configs | Verified | All example configs validate |
| Framework smoke (`scripts/setup/smoke.sh`) | Verified | Frontmatter, `bash -n`, `py_compile`, configs |
| Real iPhone with Appium/WDA | Not verified | Needs hardware and your own signing assets |
| Real Android device / emulator run | Not verified | Scripts syntax-checked and dry-run only |
| Live Linear, QA Sphere, GitHub MCP servers | Not verified | Documented behaviour, to be confirmed on first use |
| macOS and Windows hosts | Not verified | Scripts are bash/Python; Windows would need WSL |
| API scripts against a live API | Not verified | Exercised without a real service |

## Known limitations

- Hardware- and credential-dependent parts are "not verified on a new machine" until you repeat their setup.
- Web runner: one page per scenario, Chromium only, hand-written selectors.
- Video highlights are fixed boxes; there is no narration or text-to-speech.
- Design comparison is guided inspection, not pixel diffing.
- Case audit finds structural problems only; it cannot judge correctness.

## Troubleshooting

[docs/troubleshooting.md](docs/troubleshooting.md).

## Documentation index

[getting-started](docs/getting-started.md), [quick-start](docs/quick-start.md), [architecture](docs/architecture.md), [agents-reference](docs/agents-reference.md), [skills-reference](docs/skills-reference.md), [new-project-setup](docs/new-project-setup.md), [security](docs/security.md), [troubleshooting](docs/troubleshooting.md), [component-inventory](docs/component-inventory.md), [EXTRACTION-MANIFEST](docs/EXTRACTION-MANIFEST.md), [SECURITY-AUDIT](docs/SECURITY-AUDIT.md), [CHANGELOG](CHANGELOG.md).

## License

All rights reserved by the author until a license is chosen.
