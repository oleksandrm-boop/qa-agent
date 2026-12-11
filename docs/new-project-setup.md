# Setting up a new project

Step by step, using the scripts in `scripts/setup/`.

1. **Check the machine.** `bash scripts/setup/doctor.sh`. Install what the platforms you need require (README requirements table).
2. **Install the framework into the project.** `bash scripts/setup/install.sh --scope project --target <project> --dry-run`, then without `--dry-run`. Symlinks keep updates in sync; use `--copy` to freeze a version.
3. **Create the config.** `bash scripts/setup/init_project.sh --target <project> [--example NAME]`. It never overwrites an existing `qa.project.yaml`. Add `qa.project.yaml` and the output directories to the project's `.gitignore`.
4. **Fill the config.** Fields:
   - `project`: `name`, `repo_path`, `default_environment` (must be non-production).
   - `environments.<name>`: `api_base_url`, `web_urls{app: url}`, `production: true|false`.
   - `apps[]`: `name`, `type` (`web|ios|android|api`), `url_ref` (web), `bundle_id` (iOS), `package_name` (Android), `openapi` (API), `roles`, `auth_method`, `credential_ref`.
   - `design_sources`, `integrations` (`linear`, `qasphere`, `github`, each with `mode: read-only|write`), `test_accounts` (variable names), `devices`, `browsers`.
   - `data_policy` (`prefix`, `cleanup`), `production_restrictions` (`allow_writes: false`, `allow_destructive: false`, `hosts`), `allowed_writes`, `output_dirs`, `recording`.
5. **Export credentials** as environment variables named in the config (see `.env.example`). Never write values into the config; the validator rejects secret-looking literals.
6. **Validate.** `python3 scripts/setup/load_config.py <project>/qa.project.yaml` prints the summary and `config OK`, or lists errors and exits 1.
7. **Set up platforms** you need: [web-setup.md](web-setup.md), [android-setup.md](android-setup.md), [ios-setup.md](ios-setup.md).
8. **Connect integrations** (optional): [mcp-integrations.md](mcp-integrations.md), [linear-integration.md](linear-integration.md), [qasphere-integration.md](qasphere-integration.md). Keep `mode: read-only`.
9. **Smoke.** `bash scripts/setup/smoke.sh`, then a read-only dry run: ask `qa-orchestrator` for a story analysis only.
10. **Record decisions** that are project-specific (status names, label conventions, bug template) in the project's own CLAUDE.md, not in this framework.
