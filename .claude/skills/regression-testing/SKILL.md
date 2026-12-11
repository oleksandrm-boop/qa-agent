---
name: regression-testing
description: Design, validate and run regression suites - risk-based prioritization, smoke/full/targeted selection, cross-app E2E, coverage analysis, case-quality audit, deduplication and test-management integration - while keeping design, validation, execution and result as separate things. Use for regression planning, suite cleanup or case auditing.
---

# Regression testing

## Purpose
Keep regression work honest. A suite has four independent lifecycles: **design** (cases exist), **validation** (cases are checked against sources and the product), **execution** (cases were run on a build), **result** (outcome of that run). A documented or validated case is not a passed case.

## When to use
- Planning smoke, full or targeted regression for a release or a change.
- Auditing or cleaning an existing case library (duplicates, vague cases).
- Mapping coverage of stories/requirements to cases.
- Preparing or reporting a regression run.

## Required inputs
- Scope: release/change list, areas, or the case export.
- Project config (`QA_PROJECT_CONFIG`) for apps, roles, environments, test-management integration and mode.
- For audits: exported cases as JSON or CSV.

## Dependencies
- Optional test-management integration (read-only unless `mode: write` and the user approves the specific action).
- `scripts/reporting/audit_cases.py` (Python 3 stdlib) for the case-quality audit; sample input in `examples/sample-cases.json`.
- Agents: `regression-qa` (owner), plus `web-qa`, `api-qa`, `ios-qa`, `android-qa` for execution; `qa-reporting` for report files.
- Templates: `templates/test-case.md`, `templates/test-checklist.md`.

## Supported platforms
Web, API, iOS, Android, and cross-app flows.

## Workflow
1. Define the goal: smoke (is the build testable), targeted (changed area plus neighbours), full (release gate). Record build and environment.
2. Risk-based selection. Score each area: change proximity, business criticality, defect history, usage frequency, integration fan-out. Order: P0 smoke -> targeted -> full. State what is deliberately excluded and why.
3. Cross-app E2E: list user journeys crossing apps (for example create in an admin app, consume in a mobile app, verify via API). Each journey has one owner agent per step and explicit data hand-off.
4. Coverage analysis: map requirements/stories -> cases -> last execution. Report uncovered requirements, cases without requirement, stale cases (not run in N releases, N from config or stated).
5. Case-quality audit: run `python3 scripts/reporting/audit_cases.py <cases.json|csv> --format md` and apply the checklist below; fix findings as proposals, not silent edits.
6. Deduplicate: merge candidates by normalized title and by identical step sequences; keep the case with better preconditions/expected results; list removed IDs.
7. Validate cases (separate from execution). For each case assign a validation status:
   - VERIFIED: checked against the product on a build and behaves as written.
   - PARTIAL: some steps verified, others not.
   - NOT-VERIFIABLE: cannot be checked here (hardware, third party, data).
   - REQUIREMENTS-VERIFIED: matches the requirements/spec but not run on product.
   - NEEDS-CORRECTION: contradicts product or sources; fix proposed.
   - NEEDS-CLARIFICATION: requirement unclear; question raised.
8. Execute the selected set via platform agents. Each executed case gets a result: PASSED, FAILED, BLOCKED, NOT TESTED, and so on (see `story-testing` vocabulary). Never infer a result from a validation status.
9. Report: totals per result, per area, per priority; failures with bug drafts after duplicate check; blocked list with reasons; coverage deltas; recommendation (go/no-go inputs, not a decision).
10. Sync with test management only after approval: new runs, results, case edits are write actions. Default is to produce an import-ready file and a diff of proposed changes.

### Case-quality audit checklist
- Title states behaviour and condition, not "test login" / "check page".
- Preconditions list account/role, data, environment, build.
- Test data is explicit and uses the `QA-` prefix for created records.
- Every step has an observable expected result; the final expected result is verifiable.
- One purpose per case; no hidden dependency on another case's side effects.
- Cleanup stated when data is created.
- Priority and area tags present and from the agreed tag set; no near-duplicate tags.
- No duplicate titles; no copy-pasted steps across cases without reason.
- Platform stated; no case that mixes unrelated platforms.
- Traceable to a requirement or story key.

## Output format
Regression plan (scope, risk table, selected cases, exclusions), audit report (findings by case ID and rule), validation summary table, run report (results matrix, defects, blocked, coverage), all as Markdown; machine-readable CSV/JSON where a script emits it.

## Restrictions
- documented != validated != executed != passed. Never report a case as passed because it exists or was validated.
- Test-management writes, case deletions and merges require explicit approval per action; default read-only.
- Non-production only; no code edits; test data prefixed and cleaned.

## Example prompt
"Plan a targeted regression for the 2.4 release touching checkout and profile, audit the existing checkout cases with audit_cases.py, and list which cases would be validated before we run anything."

## Known limitations
- `audit_cases.py` finds structural and wording problems only; it cannot tell whether a case is correct.
- Risk scoring is a guided heuristic and depends on the history you supply.
- Test-management field names vary; the script accepts configurable column names but exports must be mapped by the user.
