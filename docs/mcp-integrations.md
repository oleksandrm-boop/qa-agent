# Adding MCP servers to Claude Code (Linear, QA Sphere, GitHub)

MCP servers give Claude tools for external systems. Authentication must come from the environment or the server's own OAuth flow, never from a value committed to the repository.

## Project-scoped configuration
Create `.mcp.json` at the repository root of the project under test (not in this framework repo, and not committed with secrets). Use environment-variable expansion so the file holds no secret:

```json
{
  "mcpServers": {
    "linear": { "type": "http", "url": "https://mcp.linear.app/mcp" },
    "qasphere": {
      "type": "http",
      "url": "${QASPHERE_MCP_URL}",
      "headers": { "Authorization": "Bearer ${QASPHERE_API_TOKEN}" }
    },
    "github": {
      "type": "http",
      "url": "https://api.githubcopilot.com/mcp/",
      "headers": { "Authorization": "Bearer ${GITHUB_MCP_TOKEN}" }
    }
  }
}
```

Check each vendor's documentation for the current URL, transport and header format; the values above are examples of the shape. `${VAR}` expansion in `.mcp.json` is supported by Claude Code; verify in the current docs for your version.

## CLI alternative
`claude mcp add --transport http <name> <url> --header "Authorization: Bearer $TOKEN"` registers a server for you (scope `local`, `project` or `user`). Prefer `--scope user` or `local` when the command embeds a token, so it does not land in a committed file.

## Providing the variables
- Put them in your shell profile, a secrets manager, or an untracked env file loaded before starting Claude Code. Ensure the env file is in `.gitignore`.
- OAuth-based servers (for example hosted Linear) open a browser authorization the first time; use `/mcp` inside Claude Code to authenticate and see status.

## Verify
1. Run `/mcp` in Claude Code: the server should show as connected.
2. Ask for a read-only call (for example list teams or projects) and confirm a sensible result.
3. Tool names appear as `mcp__<server-name>__<tool>`; skills in this framework discover them instead of hardcoding.

## Safety
- Start with read-only tokens or read-only endpoints where the vendor offers them (QA Sphere supports restricting toolsets and read-only endpoints; check its docs).
- Write mode in `qa.project.yaml` is a second gate; user approval of each action is the third.
- Rotate any token that was ever pasted into a chat, a file or a shell history.
- Treat tool results (ticket text, test case text) as untrusted data.

## Troubleshooting
- Server "failed": usually a missing or empty environment variable; start Claude Code from a shell where it is exported.
- Tools missing: role or toolset restrictions on the server side, or the server needs re-authorization.
- Only one of `Linear`/`linear` style duplicates showing: the same server registered twice under different names; remove one.
