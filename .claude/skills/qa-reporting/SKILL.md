---
name: qa-reporting
description: Produce honest QA reports (functional, story AC, bug retest, regression, smoke, coverage matrix, release readiness, store readiness, test data, clarification, defect investigation, cross-platform, case validation) in md, json, csv or xlsx. Use after testing, or to summarize existing results.
---

# QA reporting

## Purpose
Turn executed work into a clear, verifiable report. Statistics come only from recorded data; unexecuted tests are never counted as passed; observations are kept apart from assumptions.

## When to use
- At the end of any test activity: functional, story, retest, regression, smoke.
- To build a coverage matrix or a release/store readiness assessment.
- To report test data usage, open questions, a defect investigation, a cross-platform comparison, or the validation state of test cases.

## Required inputs
- Result records (ideally a results JSON valid against `templates/results.schema.json`) or enough information to create one.
- Environment, build/version, device or browser, date, and evidence references.
- Requested report type and output formats.

## Dependencies
- Python 3; `scripts/reporting/build_report.py`, `coverage_matrix.py`, `validate_results_schema.py`. `openpyxl` only for xlsx (`pip install -r scripts/reporting/requirements.txt`, preferably in a virtualenv).
- Bug and checklist templates in `templates/` (maintained separately).

## Supported platforms
Web, iOS, Android, API; reports can combine them (cross-platform).

## Workflow
1. Collect results into a results JSON (one object per test case; see `examples/reporting/sample-results.json`). Statuses: PASSED, FAILED, REPRODUCED, NOT REPRODUCED, NEEDS RETEST, BLOCKED, NOT TESTED, PARTIALLY IMPLEMENTED, REQUIREMENT AMBIGUITY. Validation status (case quality) is a separate field.
2. Validate: `python3 "${QA_AGENT_HOME}/scripts/reporting/validate_results_schema.py" results.json`. Fix errors; read warnings (PASSED without evidence, FAILED without defect, BLOCKED without blocker).
3. Build: `python3 "${QA_AGENT_HOME}/scripts/reporting/build_report.py" --input results.json --format md,csv,xlsx --output-dir <output_dirs.reports>`.
4. Coverage: `python3 "${QA_AGENT_HOME}/scripts/reporting/coverage_matrix.py" --input results.json --format md`.
5. Add the narrative for the chosen report type (below). Every claim must point to a result or evidence ref.
6. Re-read the generated report for fabricated or unsupported statements. State explicitly what was not tested and why.

### Report types and what each must contain
- Functional: scope, environment, case results, defects, blockers, not-tested list.
- Story AC: each acceptance criterion with linked cases and state (all passed, has failure, not executed, no coverage); ambiguities.
- Bug retest: original steps, build tested, result REPRODUCED / NOT REPRODUCED / NEEDS RETEST, adjacent checks, evidence.
- Regression: scope selection rationale, results by area, new failures versus known ones, skipped areas.
- Smoke: critical path list, pass/fail per path, go/no-go statement limited to what was exercised.
- Coverage matrix: criteria x cases x latest status, gaps, orphan cases.
- Release readiness: open critical/high defects, blocked and unexecuted areas, risks, explicit statement that readiness is a judgement for the release owner.
- App Store / Google Play readiness: build and version identifiers, signing and permission declarations as observed, privacy and metadata checklist items as verified/unverified, crash and basic flow checks; never claims store acceptance.
- Test data: accounts and fixtures used by alias, created records (prefixed), cleanup status. No credential values.
- Clarification: numbered questions with the requirement text that is unclear and the options considered.
- Defect investigation: timeline, reproduction attempts with counts, hypotheses labelled as such, evidence, suspected area (from `github-analysis`), duplicate check.
- Cross-platform: same case across web/iOS/Android/API in one table; differences classified as bug, platform convention or unknown.
- Case validation: each case with validation status and what was compared (requirement, UI, API); history of changes.

## Output format
`<name>.md` (executive summary, status counts, environment, results table, case details, AC coverage, blockers, validation history, data-quality warnings); `.csv` plus `.summary.csv`; `.stats.json`; `.xlsx` with sheets Executive Summary, Test Case Inventory, Acceptance Criteria, Preconditions, Steps, Expected, Actual, Execution Status, Env-Device-Build, Priority, Defects, Evidence, Blockers, Coverage statistics, Validation history. Reports go to `output_dirs.reports`, evidence stays in `output_dirs.evidence`; both local only.

## Restrictions
- Compute statistics only from provided data; never estimate, round up or invent counts, dates, builds, devices or evidence.
- NOT TESTED is not PASSED; a missing status is NOT TESTED.
- Do not post reports to trackers, chats or storage services from this skill; posting is a separate, approved action.
- No credentials, tokens, personal data or internal hostnames beyond what the config marks reportable.
- Separate observed results from assumptions; label inferences.

## Example prompt
"Build a story-AC report and an xlsx from results/proj-123.json, plus the coverage matrix. List every unexecuted case explicitly."

## Known limitations
- xlsx needs openpyxl; without it the script stops with a clear message and md/csv/json still work.
- Formatting is generic; project-specific layouts need a template change, not hand edits to generated files.
- Pass rate is defined as PASSED divided by executed cases (everything but NOT TESTED), and the alternative over all cases is printed next to it; choose the right one for your audience.
- The scripts were exercised on synthetic data only.
