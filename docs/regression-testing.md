# Regression testing

Skill: `.claude/skills/regression-testing`. Agent: `regression-qa`. Script: `scripts/reporting/audit_cases.py`. Sample: `examples/sample-cases.json`.

## Four separate things
| Concept | Question | Vocabulary |
|---|---|---|
| Design | Does the case exist? | n/a |
| Validation | Is the case correct against sources/product? | VERIFIED, PARTIAL, NOT-VERIFIABLE, REQUIREMENTS-VERIFIED, NEEDS-CORRECTION, NEEDS-CLARIFICATION |
| Execution | Was it run on a build? | build + date |
| Result | What happened? | PASSED, FAILED, BLOCKED, NOT TESTED, ... |
A documented or validated case is never a passed case.

## Planning
Risk-based: change proximity, criticality, defect history, usage, integration fan-out. Smoke (P0) -> targeted -> full. Cross-app journeys list one owner per step and the data hand-off.

## Case audit script
```
python3 scripts/reporting/audit_cases.py examples/sample-cases.json
python3 scripts/reporting/audit_cases.py cases.csv --format csv --allowed-tags auth,smoke
python3 scripts/reporting/audit_cases.py export.csv --title-field "Title" --expected-field "Expected Result" --tags-field Labels
```
Input: JSON (list or `{"cases": [...]}`) or CSV. Steps may be a list of objects with `action` and `expected`. Options: `--format md|json|csv`, `--delimiter`, `--allowed-tags`, `--*-field` column mapping, `--fail-on-findings`. Rules: empty or vague titles, missing preconditions, steps, expected results, priority, tags, duplicate normalized titles, inconsistent tag spellings, tags outside an allowed set. The script is read-only.

## Test management
Read-only by default. Creating runs, submitting results, editing or removing cases needs config `mode: write` and explicit approval of each action. The default output is a proposed-change list.

## Troubleshooting
- Everything flagged "missing-expected": your export uses other key names; use the `--expected-field` / `--steps-field` options.
- CSV with semicolons: `--delimiter ';'`.

## Limitations
The audit finds structure and wording issues, not wrong cases. Risk scoring is heuristic. Test-management sync not verified on a new machine.
