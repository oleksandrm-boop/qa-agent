# Linear integration

Read stories, acceptance criteria, comments and bugs through a Linear MCP server. The `linear-integration` skill defines the workflow.

## Setup
1. Add a Linear MCP server to Claude Code (see `docs/mcp-integrations.md`) and complete its authorization.
2. In the project config set `integrations.linear.team` (team key such as `PROJ`) and `integrations.linear.mode: read-only`.
3. Check the tool list for `get_issue`, `list_comments`, `list_issues`. The tool prefix depends on the name you gave the server.

## Read-only by default
Writes (comments, status changes, new issues, label changes) require both `mode: write` in the config and explicit user approval of that exact action. The agent shows the exact text first and reads the result back after writing. Existing titles, descriptions and acceptance criteria are never rewritten.

## Typical flows
- Story intake: `get_issue` plus `list_comments`, extract numbered acceptance criteria, list questions.
- Duplicate check before a bug draft: keyword searches over open and closed issues of the team.
- Ready-for-QA review: testability of each criterion, environment and data, dependencies.
- Drafts are local markdown in the reports directory.

## Troubleshooting
- No Linear tools listed: server not connected or not authorized; re-run the MCP authorization.
- Missing comments: fetch them with the separate comment listing; pagination cursors must be followed.
- Broken image links: signed URLs expire in minutes; fetch again when needed.
- Status or label not found: they are per team; list them for the configured team first.

## Limitations
Not verified against a live workspace from this repository. Tool names reflect the public Linear MCP server and may change.
