---
name: story-testing
description: Full-cycle QA of one user story or ticket - read it from the tracker, analyze acceptance criteria, find gaps, build a checklist, delegate execution to the right platform agent, collect evidence, draft defects and a report. Use when asked to "test PROJ-123" or "QA this story".
---

# Story testing

## Purpose
Take a single story from "ready for QA" to an evidence-backed verdict without silently trusting the ticket or the implementation. The ticket is a claim; the contract order is API spec / approved requirements > designs > implementation > live behaviour.

## When to use
- A story, task or sub-task needs functional verification on a non-production environment.
- You want a checklist, a defect draft list and a report, not just ad-hoc poking.
Not for: pure bug retest (use `bug-retest`), requirement review only (use `requirements-analysis`), suite maintenance (use `regression-testing`).

## Required inputs
- Ticket key or URL (e.g. `PROJ-123`) or pasted ticket text.
- Project config via `QA_PROJECT_CONFIG` (default `./qa.project.yaml`): environments, apps, roles, test-account references, integration modes.
- Target environment (defaults to `default_environment`; never production).

## Dependencies
- Tracker access through the configured integration (read-only unless `mode: write` and the user authorizes a specific action). If unavailable, ask the user to paste the ticket.
- Skills: `requirements-analysis`, `design-validation` (when designs exist), `bug-retest` (for linked bugs).
- Agents for execution: `web-qa`, `api-qa`, `ios-qa`, `android-qa`; `demo-video` for recordings; `qa-reporting` for report files.
- Templates: `templates/test-checklist.md`, `templates/qa-story-report.md`, `templates/bug-report.md`.

## Supported platforms
Web, API, iOS, Android (via delegated agents). The skill itself is platform-neutral.

## Workflow
1. Load config; confirm environment is non-production and note `allowed_writes`.
2. Read the ticket: description, acceptance criteria (AC), comments, attachments, linked issues, linked bugs, labels (platform/app). Record exactly what was read.
3. Analyze AC with `requirements-analysis`. Output a gap list: missing, ambiguous, contradictory AC, unstated validation/permission/error cases. Stop and ask the user if a gap blocks testing; do not guess expected results.
4. Review supporting material read-only: API spec, code diff or PR (to find risk areas, never to define expected behaviour), designs (`design-validation`).
5. Build the checklist from `templates/test-checklist.md`: one row per AC, plus edge, negative, permission, state-transition and integration rows. Mark each row with platform and priority.
6. Pick the executing agent per row from the app type in config (web -> `web-qa`, api -> `api-qa`, ios -> `ios-qa`, android -> `android-qa`). Cross-app flows are split per app with an explicit hand-off of test data.
7. Confirm build/version and environment before executing (record build id, commit, API base URL).
8. Execute. Create test data with the `QA-` prefix, record IDs for cleanup. Capture evidence per row: screenshot, network trace, log excerpt, short recording where useful. Evidence stays local under `output_dirs.evidence`.
9. Classify every row (vocabulary below). Anything not run is NOT TESTED with the reason.
10. For each FAILED row, reproduce once more, then run the duplicate check: search the tracker for open issues with the same symptom, screen and error text; link rather than re-file. Draft a bug with `templates/bug-report.md`.
11. Clean up test data. Report anything left behind.
12. Write the story report from `templates/qa-story-report.md` (delegate file generation to `qa-reporting` if present). Present drafts to the user; post to the tracker only on explicit per-action approval.

## Result classification vocabulary
- PASSED - executed, observed result matches the expected result.
- FAILED - executed, observed result differs from a valid expectation.
- REPRODUCED / NOT REPRODUCED - for a reported defect.
- NEEDS RETEST - fix expected but not yet verifiable (wrong build, data missing).
- BLOCKED - could not execute (environment, access, data, dependency); name the blocker.
- NOT TESTED - not attempted; never counted as passed.
- PARTIALLY IMPLEMENTED - some of the AC delivered.
- REQUIREMENT AMBIGUITY - expected behaviour cannot be decided from sources; raise a question.

Story verdict: PASSED only if every in-scope row is PASSED. Any FAILED -> FAILED. Otherwise BLOCKED / PARTIALLY IMPLEMENTED with reasons.

## Output format
Markdown story report: scope, environment and build, AC coverage table, results table with evidence links, defect drafts, clarification questions, not-tested list with reasons, observed facts separated from assumptions, verdict, cleanup status.

## Restrictions
- No production. No source-code edits, commits or pushes.
- No tracker comments, status changes or ticket creation without explicit approval of that specific action.
- Do not mark unexecuted rows as passed; do not adjust expected results to match behaviour.
- Credentials only from env/secret store references in config; never print or store them.
- Recordings and evidence stay local.

## Example prompt
"Test PROJ-123 on the qa environment. Analyze the AC first, show me the checklist, then run web and API checks and draft any bugs. Do not post anything to the tracker."

## Known limitations
- Cannot judge visual fidelity without a design source; use `design-validation`.
- Mobile execution depends on a connected device or emulator and on the platform agents being set up.
- Duplicate detection is a search heuristic, not a guarantee.
