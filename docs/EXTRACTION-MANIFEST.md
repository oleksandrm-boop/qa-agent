# Extraction manifest

## Provenance, stated plainly

This framework was **independently recreated as generic implementations** after the author audited the QA tooling they had previously used in project work, to learn which capabilities and failure modes a QA agent framework needs. It is not an extraction or a copy.

- **Nothing was copied verbatim.** Every skill, agent, script, template and document in this repository was written fresh, from public methodology and public tool documentation (Appium, XCUITest, WebDriverAgent, Playwright, adb, scrcpy, ffmpeg, OpenAPI, the Claude Code skill and agent formats).
- **No data was taken:** no recordings, screenshots, exports, test cases, spreadsheets, evidence, credentials, account values, certificates, signing assets or git history.
- Project, company and environment names, hosts, identifiers and paths do not appear in this repository; all examples use the synthetic project "Acme".
- Employer or client material remains with its owner and was not used as content.

## Source categories and decisions

| Source component category | Intended destination | Ownership / authorization status | Action | Reason |
| --- | --- | --- | --- | --- |
| Project-specific mobile QA skill (employer repository) | `ios-device-testing`, `android-device-testing`, `story-testing` | Employer/client material: not copied | Independently recreated (generic) | Reusable method kept; project rules, ids and wording excluded |
| Project-specific QA skills for web portals (employer repository) | `web-testing`, `story-testing` | Employer/client material: not copied | Independently recreated (generic) | Replaced by config-driven scenarios against a synthetic site |
| Mobile device scripts and docs (employer repository) | `scripts/ios/`, `scripts/android/`, `docs/ios-setup.md`, `docs/android-setup.md` | Employer/client material: not copied | Independently recreated (generic) | Only failure modes were learned (for example the lock fd-inheritance pitfall); code rewritten and regression-tested |
| Headless web runner (employer repository) | `scripts/web/run_scenario.cjs` | Employer/client material: not copied | Independently recreated (generic) | New JSON scenario format and config resolution |
| Demo and video skills (employer repository) | `demo-recording`, `video-instructions`, `scripts/video/`, `templates/video/` | Employer/client material: not copied | Independently recreated (generic) | ffmpeg recipes rewritten; synthetic media only |
| Project-knowledge skill (employer repository) | none | Employer/client material | Excluded | Contains product and business knowledge; framework takes it from the project's own docs via config |
| Design-QA skill (employer repository) | `design-validation` | Employer/client material: not copied | Independently recreated (generic) | Generic method without product prototypes |
| API test report skill (employer repository) | `api-testing`, `qa-reporting` | Employer/client material: not copied | Independently recreated (generic) | Report layout redesigned around a results schema |
| QA subagents (employer repository) | `.claude/agents/` | Employer/client material: not copied | Independently recreated (generic) | Role split redesigned (orchestrator plus platform agents) |
| Regression-suite documents, Excel and JSON (employer/client) | none | Employer/client material | Excluded | Real cases and data; only synthetic `examples/sample-cases.json` exists here |
| Evidence and recordings | none | Employer/client material | Excluded | May contain personal or confidential data |
| Test-management and tracker plugin skills (third-party plugin) | `linear-integration`, `qasphere-integration`, `github-analysis` | Third-party / employer configuration | Independently recreated (generic); generalized lessons only | Only generic lessons kept; no plugin text reused |
| User-level synced skills (author's own tooling) | generic methodology only | Author's own, but derived from employer work | Generalized | General practices (draft-first writes, result vocabulary) kept as methodology |
| Third-party open-source tools (Appium, Playwright, ffmpeg, adb, scrcpy, libimobiledevice, pymobiledevice3) | referenced in docs and scripts | Third-party OSS under their own licenses | Referenced, not bundled | Users install them; `scripts/web/node_modules` is a local, git-ignored install |

## Notes
- Generic lessons (such as "never mark unexecuted tests as passed", "draft first, write after approval", "a CDN may block plain HTTP clients") are methodology, not protected content.
- If you plan to publish, run the checks in [SECURITY-AUDIT.md](SECURITY-AUDIT.md) and confirm you hold the rights to everything in this repository.
