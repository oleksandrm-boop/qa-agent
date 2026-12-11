# Requirements analysis

Skill: `.claude/skills/requirements-analysis`. Agent: `requirements-analyst`. Template: `templates/clarification-report.md`.

## What it does
Decomposes acceptance criteria into atomic statements, traces them to requirements, designs, API contracts and business rules, and reports missing, ambiguous and contradictory criteria plus gaps in edge cases, validation, permissions, error handling, state transitions and integrations.

## Setup
- Set `QA_PROJECT_CONFIG` (or keep `./qa.project.yaml`). Roles come from `apps[].roles`.
- Configure a read-only tracker integration, or paste the ticket text into the prompt.
- Provide an API spec path/URL if contract comparison is wanted.

## Usage
Ask the orchestrator or the analyst directly: "Analyze the AC of PROJ-210 against the spec; produce the clarification report." Output goes to `output_dirs.reports`. XLSX output is produced with the reporting scripts (see the docs index for the command); without them you get Markdown only.

## Source priority
API spec > approved requirements > designs > ticket text > implementation. Implementation is never the oracle.

## Troubleshooting
- Findings lack evidence quotes: the source was not readable; check it appears under "Sources not reviewed".
- Too many "ambiguous" findings: supply the product glossary or business-rule document.

## Limitations
Cannot discover requirements nobody wrote; comments on tickets are never posted without explicit per-action authorization; not verified against a real tracker on a new machine.
