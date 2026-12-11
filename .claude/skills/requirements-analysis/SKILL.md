---
name: requirements-analysis
description: Compare acceptance criteria against requirements, designs, API contracts and business rules to find missing, ambiguous or contradictory criteria and untested risk areas, and produce a clarification report. Use before testing a story or when AC look incomplete.
---

# Requirements analysis

## Purpose
Find problems in the requirements before they become defects: AC that cannot be tested, that contradict other sources, or that leave important behaviour unspecified.

## When to use
- Start of `story-testing`.
- A ticket looks vague, or implementation and AC disagree.
- Before writing test cases for a feature.

## Required inputs
- Ticket text and AC (from tracker or pasted).
- Any of: product requirements/PRD pages, API spec (OpenAPI), design links, business-rule documents, related tickets.
- Project config (`QA_PROJECT_CONFIG`) for roles, apps and environments.

## Dependencies
- Read access to the tracker and docs sources configured under `integrations`.
- Reporting scripts (owned by the reporting module) to turn the Markdown report into XLSX: see `scripts/reporting/` and `docs/` index for the exact command. If the script is missing, deliver Markdown only and say so.
- Template: `templates/clarification-report.md`.

## Supported platforms
Platform-neutral (web, API, iOS, Android).

## Workflow
1. Extract every AC as an atomic, numbered statement (AC-1, AC-2 ...). Split compound sentences.
2. Collect the other sources and note their version/date. Contract order: API spec > approved requirements > designs > ticket text > implementation.
3. Trace each AC to sources. Mark: covered, partially covered, uncovered, contradicted.
4. Run the analysis passes, recording a finding for each hit:
   - Missing AC: no statement for a behaviour the sources imply.
   - Ambiguous AC: words like "fast", "appropriate", "etc.", unclear actors or units.
   - Contradictory AC: AC vs AC, AC vs design, AC vs API schema, AC vs business rule.
   - Edge cases: empty, max/min length, boundaries, unicode, duplicates, concurrency, timezones, offline/retry.
   - Validation: required fields, formats, server vs client rules, error text.
   - Permissions: each role in config x each action (allowed, denied, hidden).
   - Error handling: network failure, 4xx/5xx, partial failure, messages shown.
   - State transitions: allowed and forbidden transitions, idempotency, what happens to dependents.
   - Integration risks: other apps/services touched, data contracts, notifications, side effects.
5. For each finding write: ID, type, AC reference, evidence (source and quote location), impact, a concrete question, a suggested default clearly labelled as an assumption, and severity (blocker / important / minor).
6. Derive testability notes: which AC can be tested now, which need data or clarification.
7. Fill `templates/clarification-report.md`. Save to `output_dirs.reports`.
8. If the reporting scripts exist, convert the findings table to XLSX with them; state the produced paths. Otherwise provide the Markdown and the findings as CSV-ready table.
9. Present to the user. Offer a draft comment for the ticket; do not post it.

## Output format
Clarification report (Markdown, plus XLSX when scripts are available): summary counts per severity, findings table, per-AC traceability table, assumptions, testability notes, open questions list.

## Restrictions
- Never comment on tickets or message people without explicit authorization for that specific action.
- Do not treat the implementation as the expected behaviour; report conflicts instead.
- Keep observed facts, source quotes and assumptions in separate columns.
- Do not edit tickets, specs or code.

## Example prompt
"Analyze the AC of PROJ-210 against the API spec and the checkout design. Produce the clarification report and the XLSX, do not post anything."

## Known limitations
- Quality depends on source access; unreadable sources are listed as "not reviewed".
- Cannot detect requirements nobody wrote down; it flags suspicious silences only.
- Design comparison here is at requirement level; pixel-level checks belong to `design-validation`.
