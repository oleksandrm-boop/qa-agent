# Changelog

## 0.1.0 - 2026-12-11 (initial release)

- Nine subagents: `qa-orchestrator`, `requirements-analyst`, `web-qa`, `api-qa`, `ios-qa`, `android-qa`, `regression-qa`, `demo-video`, `qa-reporter`.
- Fifteen skills: story testing, requirements analysis, design validation, bug retest, regression testing, web, API, iOS and Android testing, demo recording, video instructions, QA reporting, and Linear, QA Sphere and GitHub integration.
- Project configuration template, validator (`load_config.py`) and five example configs.
- Scripts for setup (`doctor`, `install`, `init_project`, `smoke`, `load_config`, `check_links`), web (Playwright scenario runner), API (OpenAPI summary, read-only smoke), Android (status, helpers, emulator), iOS (preflight, session helper, cleanup, lock library), video (ffmpeg toolbox and spec builder), reporting (validation, reports, coverage, case audit).
- Templates for reports, checklists, bug and retest reports, results schema, and video storyboards and checklists.
- Documentation set, including security, troubleshooting, component inventory, extraction manifest and security audit.
- Verified on Linux with synthetic data: lock regression test, reporting pipeline, web example, video scripts, config validation, smoke check. Not verified: real iPhone or Android hardware, live Linear / QA Sphere / GitHub MCP servers, macOS, Windows.
