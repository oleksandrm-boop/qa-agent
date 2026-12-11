# Security audit

Pre-publication checklist for this repository. The checks below were defined by the author of the framework; results are filled in by the coordinator after scanning.

## Checks performed
1. **Forbidden-term scan**: no employer, client or product names, no real environment hosts, no project codes, no bundle ids of real apps, no workspace identifiers.
2. **Secret scan**: no tokens, passwords, API keys, private keys, certificates, provisioning profiles or `.env` files (only `.env.example` with placeholders). Tool: gitleaks if available, otherwise regex search.
3. **Personal data scan**: no real emails, phone numbers, device identifiers (UDIDs, serials), team ids.
4. **Absolute path scan**: no machine-specific absolute paths in files; paths use environment variables or relative paths.
5. **Binary and media scan**: no screenshots, recordings, archives, packages (`.apk`, `.ipa`, `.zip`), spreadsheets of real data. `.gitignore` excludes them.
6. **Dependency footprint**: `scripts/web/node_modules` is local and git-ignored; only `package.json` and the lockfile are tracked.
7. **Git history**: the repository was started fresh; no history was imported.
8. **Link and structure check**: `python3 scripts/setup/check_links.py` and `bash scripts/setup/smoke.sh`.
9. **Licensing**: no license chosen; README states all rights reserved. Third-party tools are referenced, not bundled.

## Scan results

- Forbidden-term scan: PASS. Case-insensitive search of all staged files for the source employer/project/product names, the author's account and machine names, workspace domains, bundle-id prefixes, device identifier prefixes and absolute home paths found only generic vendor/example URLs (`mcp.linear.app`, `example.qasphere.com`).
- Secret scan: PASS (regex only; gitleaks was not installed). Patterns: GitHub/Stripe/AWS/Slack/Linear tokens, JWTs, private-key headers, bearer tokens, `password|secret|token|api_key = <literal>` assignments. No matches.
- Personal data scan: PASS. No email addresses other than `example.*` / `noreply` placeholders; no phone numbers.
- Absolute path scan: PASS. No `/home/`, `/Users/` or drive-letter paths.
- Binary and media scan: PASS. No binary, image, video, archive or signing files; no files over 300 KB; no symlinks. `.gitignore` excludes media, archives, keys, profiles, env files and local configs.
- Git history review: PASS. The repository was initialised fresh; no history was imported. Verbatim-copy check: no line of 70+ characters from the source project's skills, agents, scripts or docs appears in this repository.
- Date and scanner versions: 2026-12-11; regex scans run with `git grep` against the staged index; no third-party scanner version (gitleaks not installed). Re-run with gitleaks before any future publication change.
