# Component inventory

Status "verified" means run on Linux with synthetic data (or, for static items, validated by `scripts/setup/smoke.sh`). "Not verified" means documented and syntax-checked but not run against real hardware, accounts or live services.

| Component | Purpose | Path | Dependencies | Status | Portability limits |
| --- | --- | --- | --- | --- | --- |
| Agents (9) | Roles: orchestrator, requirements, web, API, iOS, Android, regression, video, reporter | `.claude/agents/` | Claude Code | Verified (frontmatter via smoke) | Claude Code only |
| Skills (15) | Methodology per QA activity | `.claude/skills/` | Claude Code | Verified (frontmatter via smoke); behaviour on real projects not verified | Claude Code only |
| Project config template and validator | One config for every project | `templates/project-config.example.yaml`, `scripts/setup/load_config.py`, `examples/configs/` | Python 3, PyYAML for YAML | Verified | Any OS with Python |
| Setup scripts | doctor, install, init, smoke, link check | `scripts/setup/` | bash, Python 3 | Verified (doctor, smoke, check_links); install and init exercised in dry-run | Linux/macOS bash; Windows via WSL |
| Web scenario runner | JSON scenarios, evidence, video, trace | `scripts/web/run_scenario.cjs`, `yaml_to_json.cjs` | Node 18+, Playwright, Chromium | Verified on the synthetic example (needed `QA_CHROMIUM_PATH`) | Chromium only, one page per scenario |
| Web example | Synthetic site and three scenarios | `examples/web/` | Python 3, Node | Verified | none |
| API helpers | OpenAPI inventory, read-only smoke | `scripts/api/` | curl, Python 3, PyYAML for YAML | Not verified against a live API | Any HTTP API |
| Android helpers | status, adb helpers, emulator start | `scripts/android/` | adb, emulator, optional Appium/scrcpy | Not verified (syntax and dry-run only) | bash; real device behaviour varies by OEM |
| iOS helpers | preflight, Appium session helper, cleanup, lock library | `scripts/ios/`, `config/` | libimobiledevice, pymobiledevice3, Appium, flock, signed WDA | Lock library verified by test; rest not verified (needs iPhone) | Linux host, iOS 16+ (tunnel for 17+) |
| Lock regression test | Proves the fd-inheritance pitfall and fix | `tests/test_preflight_lock.sh` | bash, flock | Verified | Linux (flock) |
| Video toolbox | trim, scale, captions, highlight, title/outro, concat, compress, audio, thumbnail, inspect | `scripts/video/*.sh` | ffmpeg 6.1, ffprobe | Verified with synthetic media | Fonts and encoders depend on ffmpeg build |
| Video builder | Assemble a tutorial from a JSON spec | `scripts/video/build_video.py`, `examples/video/` | Python 3, ffmpeg | Verified with synthetic media | as above |
| Reporting scripts | validate results, build md/csv/json/xlsx, coverage matrix, case audit | `scripts/reporting/` | Python 3, openpyxl for xlsx | Verified for md/csv; xlsx depends on openpyxl | Any OS with Python |
| Reporting examples | Synthetic results, invalid results, OpenAPI, cases | `examples/reporting/`, `examples/sample-cases.json` | none | Verified | none |
| Templates | Reports, checklists, results schema, caps, video checklists | `templates/` | none | Verified (schema used by validator) | none |
| MCP integration docs | Linear, QA Sphere, GitHub setup | `docs/mcp-integrations.md`, `docs/linear-integration.md`, `docs/qasphere-integration.md` | MCP servers, tokens | Not verified against live servers | Server versions and roles vary |
| Documentation | Guides and references | `docs/`, `README.md`, `CLAUDE.md` | none | Link-checked | none |
