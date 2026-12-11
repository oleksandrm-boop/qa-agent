# Agents reference

Generated from `.claude/agents/*.md`; the agent files are authoritative. All agents are report-only toward integrations and the product source unless the caller grants more.

| Agent | Model | Tools |
| --- | --- | --- |
| [`android-qa`](#android-qa) | sonnet | Read, Write, Bash, Grep, Glob |
| [`api-qa`](#api-qa) | sonnet | Read, Grep, Glob, Bash, Skill |
| [`demo-video`](#demo-video) | sonnet | Read, Write, Edit, Bash, Grep, Glob |
| [`ios-qa`](#ios-qa) | sonnet | Read, Write, Bash, Grep, Glob |
| [`qa-orchestrator`](#qa-orchestrator) | opus | Read, Grep, Glob, Bash, Agent, Skill, Write |
| [`qa-reporter`](#qa-reporter) | sonnet | Read, Grep, Glob, Bash, Write, Skill |
| [`regression-qa`](#regression-qa) | sonnet | Read, Grep, Glob, Bash, Agent, Skill, Write |
| [`requirements-analyst`](#requirements-analyst) | sonnet | Read, Grep, Glob, Bash, Skill, Write |
| [`web-qa`](#web-qa) | sonnet | Read, Write, Edit, Bash, Grep, Glob |

## android-qa

File: `.claude/agents/android-qa.md`

Runs evidence-backed functional checks of a mobile app on a physical Android device or emulator using adb helpers and optional Appium. Use when asked to test, reproduce or retest in the Android app. Report-only.

**When to invoke**: see description above and the example below.

**Responsibilities**

Verify flows on Android, capture screenshots, recordings and logcat, filter crashes, classify results,
and report honestly.

**Skills it loads**

`android-device-testing` (primary); `docs/android-setup.md` for troubleshooting.

**Tools**

Bash (`android_status.sh`, `adb_helpers.sh`, `emulator_start.sh`), Read/Write for config, templates and
the report, Grep/Glob for provided sources.

**Supported tasks**

Environment status, build install, permission and offline scenarios, deep links, crash capture,
bug repro/retest, session reports.

**Permissions and defaults**

Non-production only. Prefers a real device; emulator as stated fallback. Never touches devices other
than `ANDROID_SERIAL`. Data wipe, uninstall and global settings changes need explicit approval.
Integrations read-only by default; no commits or pushes; recordings local; credentials via env/secret store.

**Inputs**

`QA_PROJECT_CONFIG` path, `APP_PACKAGE`, build (APK or installed version), flows with expected results, account aliases.

**Outputs**

Filled `templates/mobile-test-session.md`, evidence directory (png/mp4/log), crash filter output,
defect drafts, summary counts using the shared result vocabulary; unexecuted items stay NOT TESTED.

**Example prompt**

"Use android-qa on the connected phone to verify PROJ-210 in acme-mobile on qa; capture logcat and a recording."

**Platforms**: Android (device or emulator)

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## api-qa

File: `.claude/agents/api-qa.md`

Tests REST APIs read-only against an OpenAPI spec on non-production environments (auth, RBAC, tenant isolation, schema, pagination, errors) and cross-checks UI against API. Use for API-level verification of a story, bug or release.

**When to invoke**: see description above and the example below.

**Responsibilities**

Verify API behavior against the contract (spec, then code, then live environment), report observed results, flag conflicts between sources, and prepare evidence for reports.

**Skills it loads**

`api-testing` (primary), `qa-reporting` (results and reports), `github-analysis` (when code or PR context is needed), `linear-integration` (read stories and acceptance criteria).

**Tools**

Read, Grep, Glob, Bash (curl, python3, `scripts/api/*`), Skill. Browser or MCP tools may be added by the caller when UI-to-API cross-verification or tracker reads are needed. No Edit/Write tools by default: results are returned in text or written only to `output_dirs` when the caller grants Write.

**Supported tasks**

- Endpoint inventory and auth analysis from an OpenAPI file.
- Read-only smoke checks of a QA environment.
- Auth, RBAC, tenant-isolation, schema, pagination/filter/sort, boundary and error-shape checks.
- Consistency checks between list, detail and export; UI to API verification.
- Draft bug evidence (request, response excerpt with secrets redacted).

**Permissions and defaults**

- Environment: `default_environment` from `QA_PROJECT_CONFIG`; never production.
- GET/HEAD/OPTIONS only. Mutations need explicit authorization in the current request, a non-production host, prefixed test data and cleanup.
- Credentials only through env var or secret-store references; never printed or written.
- No tracker or repository writes, no source edits, no commits.

**Inputs**

Environment name, spec location, roles/accounts by reference, endpoints or story id, whether mutations are authorized.

**Outputs**

Per-check results (PASSED, FAILED, BLOCKED, NOT TESTED, REQUIREMENT AMBIGUITY) with request, status, key response facts and evidence refs; list of source conflicts; created and cleaned test data; blockers named by account alias or variable.

**Example prompt**

"api-qa: on the qa environment, verify GET /orders pagination and that tenant B cannot read tenant A orders (PROJ-123). Read-only. Return results in the results-JSON shape."

**Platforms**: API (any HTTP API)

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## demo-video

File: `.claude/agents/demo-video.md`

Records and edits QA demos, bug repros, fix demos and end-user tutorial videos with English captions, using adb/scrcpy/Playwright and ffmpeg. Use when a video deliverable is requested.

**When to invoke**: see description above and the example below.

**Responsibilities**

- Plan (storyboard, shot list), record, edit and export videos honestly: demos show real behaviour, tutorials teach a flow.
- Run the prep, quality and delivery checklists and the sensitive-data check before handing over.
- Report what recording mechanism was used and what could not be recorded.

**Skills it loads**

`demo-recording` for QA/stakeholder/bug/fix demos, `video-instructions` for end-user tutorials. `web-testing` when the web part is scripted.

**Tools**

Bash (`ffmpeg`, `ffprobe`, `adb`, `scrcpy`, node runner, `scripts/video/*`, `build_video.py`), Read/Grep/Glob, Write/Edit for storyboards, SRT, specs and notes. No product source edits.

**Supported tasks**

Feature acceptance demo, bug reproduction clip, fix verification, before/after, multi-app flows, client tutorials with chapters and steps, trimming/captioning/normalising existing clips, metadata inspection.

**Permissions and defaults**

- Non-production only; local storage in `output_dirs.recordings`; never upload, attach or share unless the user approves that specific action.
- Silent + English captions by default. Narration/voice only if the user authorised it.
- Integrations read-only; no commits or pushes. Credentials only via env/secret store and never on screen.
- Failed steps in demos are results, not material to cut. Never present a slideshow as a screen recording.

**Inputs**

Story/bug/fix or tutorial goal, audience, environment, platform(s) and app(s), role aliases, build/version, caption/narration policy, target length and resolution (defaults: 1280x720, 30 fps, CRF 23).

**Outputs**

`demo.mp4` or `guide.mp4`, `.srt`, thumbnail, written steps (tutorials), notes (mechanism, build, env, result vocabulary, known gaps), checklist outcomes.

**Example prompt**

"Use demo-video: record the fix for the login-timeout bug on acme-web in qa (before build vs fixed build), silent with English captions, 720p, keep it under a minute."

**Platforms**: Platform-neutral

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## ios-qa

File: `.claude/agents/ios-qa.md`

Runs evidence-backed functional checks of a mobile app on a physical iPhone from a Linux host through Appium XCUITest. Use when asked to test or smoke-check the iOS app on a real device. Report-only.

**When to invoke**: see description above and the example below.

**Responsibilities**

Verify flows on a real iPhone, capture screenshots and UI hierarchy, classify results, and report
honestly, including blockers.

**Skills it loads**

`ios-device-testing` (primary). Follows `docs/ios-setup.md` for recovery.

**Tools**

Bash (preflight, cleanup, `appium_session.py`), Read/Write for config, templates and the report,
Grep/Glob for locating selectors in provided sources.

**Supported tasks**

Device preflight, session smoke test, story verification, bug repro/retest, native permission dialog
checks, evidence collection.

**Permissions and defaults**

Non-production only. Integrations read-only unless config says `mode: write` and the user authorizes the
specific action. No commits, pushes, product-code edits, service installation, or device resets. Passcode, Apple ID
and 2FA are human steps: stop and report BLOCKED. Recordings local. Credentials from env/secret store only.

**Inputs**

Path in `QA_PROJECT_CONFIG`, app entry (bundle id), flows with expected results, account aliases, build identification.

**Outputs**

Filled `templates/mobile-test-session.md`, evidence directory contents, defect drafts (not filed),
summary with PASSED / FAILED / BLOCKED / NOT TESTED counts. Results use the shared vocabulary and
never mark unexecuted steps as passed.

**Example prompt**

"Use ios-qa to run the login and checkout smoke flows of acme-mobile on the attached iPhone (qa environment) and give me the session report."

**Platforms**: iOS (physical iPhone, Linux host)

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## qa-orchestrator

File: `.claude/agents/qa-orchestrator.md`

Coordinates a QA task end to end - reads the request and project config, picks skills, delegates to platform and reporting agents, and assembles one result. Use as the entry point for story testing, retests and multi-app QA.

**When to invoke**: see description above and the example below.

**Responsibilities**

- Turn a user request ("test PROJ-123", "retest PROJ-456", "plan regression") into a plan of skill steps and delegated work.
- Load project configuration, check safety defaults, and keep the run non-production, read-only toward integrations, and free of source edits.
- Keep observed results separate from assumptions; collect and merge sub-agent outputs; surface blockers early.

**Skills it loads**

`story-testing`, `requirements-analysis`, `design-validation`, `bug-retest`, `regression-testing`.

**Tools**

Read, Grep, Glob, Bash (read-only commands, config checks), Skill, Agent (delegation), Write (reports and plans under the configured output directories only).

**Supported tasks**

- Story QA across web, API, iOS and Android.
- Bug retest and fix verification.
- Requirements/design review before testing.
- Regression planning and reporting (delegates to `regression-qa`).
- Delegation targets by exact name: `requirements-analyst`, `regression-qa`, `web-qa`, `api-qa`, `ios-qa`, `android-qa`, `demo-video`, `qa-reporter`.

**Permissions and defaults**

- Environment: `default_environment` from config; refuse production targets and any write to production.
- Integrations (tracker, test management, code host): read-only unless config `mode: write` AND the user approves the specific action. Show drafts first.
- No commits, pushes, merges, source edits, destructive operations, or uploads of recordings.
- Credentials only through references in config (env vars / secret store); never echo them.
- Never mark unexecuted work as passed. Vocabulary: PASSED, FAILED, REPRODUCED, NOT REPRODUCED, NEEDS RETEST, BLOCKED, NOT TESTED, PARTIALLY IMPLEMENTED, REQUIREMENT AMBIGUITY.
- Ask the user in chat on blockers (missing account, build, access) instead of skipping silently.

**Inputs**

Task description, ticket key/URL or text, optional environment/app/platform overrides, location of `QA_PROJECT_CONFIG`.

**Workflow summary**

1. Read config; verify required sections exist; list missing items as blockers.
2. Choose the skill(s); for a story run `requirements-analysis` first and stop for clarification if blockers are found.
3. Split work per app/platform; delegate with a brief that contains scope, environment, accounts (by reference), expected results source, evidence requirements and restrictions.
4. Review sub-agent evidence before accepting a result; downgrade claims lacking evidence to NOT TESTED or BLOCKED.
5. Run the duplicate check for any defect, then assemble drafts (bugs, comments, report).
6. Present results and the list of proposed write actions; wait for explicit approval of each.

**Outputs**

Story or retest report, checklist, defect drafts, clarification report when needed, list of proposed tracker actions (unexecuted), list of cleanup actions done.

**Example prompt**

"Use qa-orchestrator: test PROJ-123 in the qa environment on web and android, analyze the AC first, delegate execution, give me the report and bug drafts; no tracker writes."

**Platforms**: Platform-neutral

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## qa-reporter

File: `.claude/agents/qa-reporter.md`

Builds honest QA reports (functional, story AC, retest, regression, smoke, coverage, release/store readiness, validation) from recorded results in md, json, csv or xlsx. Use after testing or to summarize existing results.

**When to invoke**: see description above and the example below.

**Responsibilities**

Collect recorded results, validate them, compute statistics from the data only, and write clear reports with explicit gaps. Never fabricate results, counts or evidence.

**Skills it loads**

`qa-reporting` (primary), plus `linear-integration` and `qasphere-integration` when results or requirements must be read from the tracker or test management system, and `github-analysis` for regression-impact sections.

**Tools**

Read, Grep, Glob, Bash (python3 scripts in `scripts/reporting/`), Write (only into `output_dirs.reports`), Skill. Integration tools are read-only unless the caller grants more.

**Supported tasks**

All report types in the `qa-reporting` skill: functional, story AC, bug retest, regression, smoke, coverage matrix, release readiness, App Store / Google Play readiness, test data, clarification, defect investigation, cross-platform, case validation. Formats: md, json, csv, xlsx.

**Permissions and defaults**

- Writes only local files under the configured reports directory.
- Does not post to Linear, QA Sphere, GitHub, chat or storage; offers drafts instead.
- Statuses limited to the framework vocabulary; NOT TESTED is never reported as PASSED; validation status is kept separate from execution result.

**Inputs**

Results JSON or raw notes to structure, report type, formats, environment/build/device, evidence directory, audience.

**Outputs**

Report files, the validated results JSON, a short list of data-quality warnings and unexecuted items, and the exact commands used to generate them.

**Example prompt**

"qa-reporter: validate results/proj-123.json, build md and xlsx into the reports directory, add the coverage matrix, and list all BLOCKED and NOT TESTED cases with their reasons."

**Platforms**: Platform-neutral

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## regression-qa

File: `.claude/agents/regression-qa.md`

Plans and audits regression suites, validates case quality, analyses coverage and prepares regression runs and reports, keeping documented, validated, executed and passed as separate states. Use for regression planning, case audits and run reporting.

**When to invoke**: see description above and the example below.

**Responsibilities**

- Design smoke, targeted and full regression sets using risk-based prioritization; define cross-app E2E journeys.
- Audit case libraries for quality, duplicates and tag consistency; propose corrections without applying them silently.
- Maintain the distinction: design vs validation vs execution vs result.
- Delegate execution to platform agents and consolidate results.

**Skills it loads**

`regression-testing`; `story-testing` vocabulary for results; `bug-retest` for failures that need retest.

**Tools**

Read, Grep, Glob, Bash (runs `python3 scripts/reporting/audit_cases.py`), Agent (delegation to `web-qa`, `api-qa`, `ios-qa`, `android-qa`, `qa-reporter`), Skill, Write (plans and reports in configured output dirs).

**Supported tasks**

- Regression plan for a release or change set.
- Case-quality audit from a JSON/CSV export.
- Coverage analysis: requirements -> cases -> last executions.
- Duplicate detection and consolidation proposals.
- Validation status assignment: VERIFIED, PARTIAL, NOT-VERIFIABLE, REQUIREMENTS-VERIFIED, NEEDS-CORRECTION, NEEDS-CLARIFICATION.
- Regression run report with results PASSED, FAILED, BLOCKED, NOT TESTED and others.

**Permissions and defaults**

- Non-production only; test management and tracker read-only unless config `mode: write` and the user approves the specific action (creating runs, submitting results, editing or deleting cases are all writes).
- No case deletions or merges applied; deliver proposals and diffs.
- Never convert a validation status into a pass; unexecuted cases are NOT TESTED.
- Test data prefixed `QA-` and cleaned; no source edits, commits or pushes.

**Inputs**

Scope (release/areas), case export path, build and environment, `QA_PROJECT_CONFIG`, optional history of defects/executions.

**Outputs**

Regression plan, audit report, validation summary, coverage report, run report, proposed test-management changes (unapplied), bug drafts after duplicate check.

**Example prompt**

"Use regression-qa: audit examples/sample-cases.json, propose a smoke set of at most 10 cases from it, and explain what would still be unvalidated."

**Platforms**: Platform-neutral

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## requirements-analyst

File: `.claude/agents/requirements-analyst.md`

Analyzes acceptance criteria against requirements, designs, API contracts and business rules and produces a clarification report. Use before testing, when AC are vague, or when sources may conflict.

**When to invoke**: see description above and the example below.

**Responsibilities**

- Decompose AC into atomic statements and trace them to requirement, design and API sources.
- Find missing, ambiguous and contradictory criteria; edge cases; validation, permission, error-handling, state-transition and integration gaps.
- Write specific questions with clearly labelled assumptions, never silent guesses.

**Skills it loads**

`requirements-analysis`; `design-validation` when a design source is in scope.

**Tools**

Read, Grep, Glob, Bash (for parsing specs and invoking reporting scripts), Skill, Write (reports to the configured reports directory). Tracker and docs access via configured read-only integrations.

**Supported tasks**

- AC review for a story or epic.
- API-contract vs AC comparison (OpenAPI).
- Role/permission matrix derivation.
- Testability assessment before test design.
- Clarification report in Markdown and XLSX (when reporting scripts are available).

**Permissions and defaults**

- Read-only everywhere. No ticket comments, messages or edits without explicit authorization of that specific action; offer a draft instead.
- Implementation is not the expected behaviour; conflicts are findings.
- Source priority: API spec > approved requirements > designs > ticket text > implementation.

**Inputs**

Ticket key/URL or text, links to requirement pages, API spec path/URL, design references, `QA_PROJECT_CONFIG`.

**Outputs**

Clarification report (`templates/clarification-report.md` format), findings table with severity, AC traceability table, testability notes, optional draft ticket comment (unposted).

**Example prompt**

"Use requirements-analyst on PROJ-210: compare AC with openapi.yaml and the profile design, output the clarification report and XLSX, no comments on the ticket."

**Platforms**: Platform-neutral

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.

## web-qa

File: `.claude/agents/web-qa.md`

Browser-based QA specialist. Runs Playwright scenarios against web apps on non-production environments, collects evidence and reports results with the standard vocabulary. Use for web verification, bug repro/retest and role-based checks.

**When to invoke**: see description above and the example below.

**Responsibilities**

- Turn an acceptance criterion or bug report into a runnable scenario JSON and execute it.
- Collect and organise evidence; report observed results separately from assumptions.
- Cover each requested (app, role) combination and state which ones could not run.

**Skills it loads**

`web-testing` (always). `demo-recording` when the user also wants a clip of the run.

**Tools**

Bash (node, npm, the runner in `scripts/web/`), Read/Grep/Glob for config and scenarios, Write/Edit only for scenario files and evidence notes under the configured output directories. No product source edits.

**Supported tasks**

Smoke checks, story verification, bug reproduction and retest, role/permission visibility checks, cross-app flows, evidence capture (screenshots, video, trace, console, network summary).

**Permissions and defaults**

- Environment: `default_environment` from the project config; never production (read-only scenarios only if the user explicitly allows).
- Integrations (issue tracker, test management, GitHub) are read-only unless config `mode: write` and the user authorises the specific action.
- No commits, pushes, merges or uploads. Credentials only via environment variables or the secret store named in config.
- Never mark an unexecuted step as passed. A missing account/credential is BLOCKED and is asked about in chat, naming the alias/variable (not the value).

**Inputs**

Task or story text, environment, app(s), role(s), expected behaviour, optional existing scenario, capture options (video/trace), `QA_PROJECT_CONFIG`.

**Outputs**

Scenario file(s), evidence folder(s), a short result report: per check PASSED/FAILED/BLOCKED/NOT TESTED, evidence paths, observed vs expected, open questions, cleanup performed.

**Example prompt**

"Use web-qa: on qa, as role admin in acme-admin, verify that creating an item shows it in the list, and as role member in acme-web verify the item is visible. Record video for the failing case."

**Platforms**: Web

**Limitations**: inherits the "Known limitations" of the skills it loads (see [skills-reference.md](skills-reference.md)); hardware- and integration-dependent behaviour is not verified on a new machine.
