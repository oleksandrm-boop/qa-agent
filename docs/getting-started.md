# Getting started

This guide takes you from a fresh clone to a first read-only QA run.

## 1. Prerequisites
Required: bash, git, Python 3, Claude Code. Everything else is per platform (see the requirements table in the [README](../README.md)). Run:

```bash
export QA_AGENT_HOME="$PWD"          # the framework root
bash scripts/setup/doctor.sh         # OK / WARN lines per tool; exits non-zero only when a core tool is missing
bash scripts/setup/smoke.sh          # frontmatter, bash -n, py_compile, example configs
```

`doctor.sh` WARN lines (for example scrcpy, openpyxl, gitleaks) mean an optional feature is unavailable, not a failure.

## 2. Install the framework into a project
Skills and agents must be visible to Claude Code in the project you test. `install.sh` links (or with `--copy` copies) them:

```bash
bash scripts/setup/install.sh --scope project --target /path/to/project --dry-run
bash scripts/setup/install.sh --scope project --target /path/to/project
```

`--scope user` installs into the user-level Claude directory instead. Existing files that point elsewhere are skipped and reported, never overwritten.

## 3. Create the project config
```bash
bash scripts/setup/init_project.sh --target /path/to/project --example mobile-with-admin-portals
python3 scripts/setup/load_config.py /path/to/project/qa.project.yaml
```
Available examples: `api-only`, `mobile-only`, `mobile-with-admin-portals`, `multi-app`, `web-only`. See [new-project-setup.md](new-project-setup.md) for every field.

## 4. Platform setup (only what you need)
- Web: [web-setup.md](web-setup.md) (`cd scripts/web && npm install`, a Chromium).
- API: needs only curl and Python 3; see [api-testing.md](api-testing.md).
- Android: [android-setup.md](android-setup.md).
- iOS (Linux host, real iPhone): [ios-setup.md](ios-setup.md). You bring your own signing assets.
- Tracker and test management: [mcp-integrations.md](mcp-integrations.md).

## 5. First run
Try the synthetic web example to see the evidence format (needs a Chromium; set `QA_CHROMIUM_PATH` if Playwright's own browser is not installed):

```bash
bash examples/web/run.sh
```

Then in Claude Code, inside your project: "Use qa-orchestrator: test PROJ-123 in qa. Analyze the AC first and show me the checklist. Read-only." More prompts: [../examples/prompts.md](../examples/prompts.md).

## 6. Where results go
Evidence, reports and recordings go to `output_dirs.evidence|reports|recordings` from your config. They are git-ignored by this repo's `.gitignore`; add the same directories to your project's `.gitignore`.
