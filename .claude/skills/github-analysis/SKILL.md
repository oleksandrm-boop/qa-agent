---
name: github-analysis
description: Read-only analysis of a repository, branch, commit or pull request for QA purposes: changed files, regression impact, whether a fix is in a given build, and review of existing tests. Use when QA needs to understand what changed or what to retest.
---

# GitHub analysis

## Purpose
Turn repository history into QA input: what changed, which features and tests are affected, whether a fix is contained in the build under test, and how good the existing automated tests are.

## When to use
- Scoping regression for a PR, a release branch or a commit range.
- Checking "is the fix for BUG-1 in build X?" before retesting.
- Reviewing existing unit/e2e/API tests for a feature before writing new cases.
- Mapping a story to the code areas it touches.

## Required inputs
- Repository: local path (`repo_path` in the project config) or `integrations.github` owner/repo.
- A reference: PR number, branch, commit sha, tag, or a range such as `v1.3.0..v1.4.0-rc1`.
- For fix checks: the commit or PR that is claimed to fix the defect, and the build's commit sha or tag.

## Dependencies
- `git` (always). Optional: GitHub CLI `gh` authenticated, or a GitHub MCP server, for PR metadata, review comments and CI status. Without them, work from the local clone only and say so.
- Reporting: `qa-reporting`.

## Supported platforms
Any repository host reachable by git. PR metadata needs GitHub specifically.

## Workflow
1. Read `integrations.github` and `repo_path` from the config. Confirm mode is read-only; this skill never needs write access.
2. Establish the refs. `git fetch` is allowed (it changes only remote-tracking refs); do not check out, reset, rebase, commit, push or merge. Prefer `git show`, `git log`, `git diff` and `git ls-tree`, which do not touch the working tree.
3. Inventory the change: `git diff --stat <base>...<head>`, `git log --oneline <base>..<head>`, list of changed files grouped by area (api, ui, migrations, config, tests, dependencies).
4. Regression impact: for each changed area name the user-visible features, API endpoints, roles and platforms that depend on it. Mark each link as "confirmed by code" (a caller or route was found) or "inferred". Flag high-risk changes: auth, permissions, migrations, payments, shared components, dependency upgrades, feature flags, config defaults.
5. Is-fix-in-build: resolve the fix commit (squash/merge commits included) and test `git merge-base --is-ancestor <fix> <build-ref>`; also check cherry-picks by subject or patch-id (`git cherry`). Report YES, NO or UNKNOWN with the commands and refs used.
6. Existing tests: find tests touching the changed files (`git grep` on route names, component names, test ids), note what they assert, what they mock, and what they do not cover. Do not run suites unless the user asks; if run, use the project's documented command and report output verbatim.
7. With `gh` or an MCP server, add PR description, linked issue, review state and CI status as separate "reported by GitHub" facts.
8. Produce the report with explicit separation: observed (diff facts), inferred (impact), unknown.

## Output format
Markdown: scope and refs; change inventory table (area, files, nature); regression-impact table (area, affected features, evidence type, suggested checks, risk); fix-in-build verdict with commands; existing-tests review; open questions. Can be fed into `qa-reporting` as a `regression` or `defect-investigation` report.

## Restrictions
- Read-only: no commit, push, merge, rebase, reset, checkout of other refs, branch or tag creation, PR comments, reviews or label changes.
- Do not edit source code or test files.
- Do not quote secrets that appear in diffs; report that a secret was found and where, without the value.
- A diff shows intent, not behavior: impact statements are hypotheses to be verified by tests.

## Example prompt
"Analyse PR 482 for regression impact on the web app and the API, and tell me whether the fix commit abc1234 is contained in the tag v1.4.0-rc2."

## Known limitations
- Squash and rebase merges change shas; ancestry checks can say NO for a fix that is present, so the skill also checks patch-ids and subjects and reports UNKNOWN when unsure.
- Impact mapping is static; dynamic dispatch, feature flags and runtime config are not visible.
- Large monorepo diffs may need to be analysed per package.
