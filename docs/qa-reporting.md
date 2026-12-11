# QA reporting

Scripts live in `scripts/reporting/`; the schema is `templates/results.schema.json`; synthetic examples are in `examples/reporting/`.

## Setup
- md, csv, json and the validator/matrix scripts need only Python 3.
- xlsx needs openpyxl: `python3 -m venv .venv && .venv/bin/pip install -r scripts/reporting/requirements.txt` (the venv is not committed).

## Pipeline
```
python3 scripts/reporting/validate_results_schema.py results.json
python3 scripts/reporting/build_report.py --input results.json --format md,csv,json,xlsx --output-dir reports/
python3 scripts/reporting/coverage_matrix.py --input results.json --format md
```
Try it with `examples/reporting/sample-results.json` (synthetic). `examples/reporting/invalid-results.json` shows validation errors.

## Rules the scripts enforce
- Statistics come only from the data. A case without status counts as NOT TESTED.
- Pass rate is printed two ways: PASSED over executed cases, and PASSED over all cases in scope. `n/a` when the denominator is zero.
- Data-quality warnings: PASSED without evidence or actual result, FAILED without defect reference, BLOCKED without blocker text, NOT TESTED with an actual result. `--strict` in the validator turns warnings into failures.
- Validation status (is the case correct) is a separate field from execution status.

## build_report.py options
`--input`, `--format md,csv,json,xlsx`, `--output-dir`, `--name`, `--stdout` (print md), `--dry-run` (print statistics, write nothing). Output: `<name>.md`, `<name>.csv` + `<name>.summary.csv`, `<name>.stats.json`, `<name>.xlsx`.

## xlsx sheets
Executive Summary, Test Case Inventory, Acceptance Criteria, Preconditions, Steps, Expected, Actual, Execution Status, Env-Device-Build, Priority, Defects, Evidence, Blockers, Coverage statistics, Validation history (plus Data quality warnings when present).

## Limitations
Exercised on synthetic data only. Report-type narratives (release readiness, store readiness, and so on) are written by the agent per the `qa-reporting` skill; the scripts produce the data-driven parts.
