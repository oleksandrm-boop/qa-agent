# QA Sphere integration

Manage test cases, runs and coverage via a QA Sphere MCP server. The `qasphere-integration` skill defines the workflow.

## Setup
1. Add the QA Sphere MCP server with an environment-variable based credential (see `docs/mcp-integrations.md`).
2. Set `integrations.qasphere.project_code` and `mode: read-only` in the project config.
3. Verify with a current-user or project-list call. Role and read-only endpoint settings change which tools exist.

## Operating lessons (apply them every time)
- Discover real field names, tags, priorities and folder ids first; do not rely on memory.
- List filters can be ignored by the server. Check that returned items match what you asked for before using counts.
- Rich text is markdown by default; escape pipes, angle brackets and leading list markers or request HTML explicitly.
- Updating steps, tags or similar lists replaces the whole list. Read the case, merge locally, send the full list, then read back.
- Publishing or finishing a state can be irreversible; confirm the action by name.
- No delete tool is exposed; fix by update or hand over for manual removal.
- Never submit results for tests that were not run.

## Excel export
Fetch cases or run data, convert to the results JSON (`templates/results.schema.json`), then `python3 scripts/reporting/build_report.py --input x.json --format xlsx` (needs openpyxl).

## Limitations
Not verified against a live QA Sphere instance from this repository; the lessons above are operating rules to confirm on first use.
