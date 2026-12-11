---
name: api-testing
description: Test REST APIs read-only by default (auth, authorization, status codes, schema, CRUD, pagination, boundaries, errors, RBAC, tenant isolation, consistency, UI to API cross-checks) against an OpenAPI spec. Use when a story, bug or release needs API-level verification on a non-production environment.
---

# API testing

## Purpose
Verify the behavior of an HTTP/REST API against its contract (OpenAPI spec first, then handler code, then the live environment) and report observed results separately from assumptions.

## When to use
- A story or bug touches an endpoint, a payload, a permission or a status code.
- A UI result must be confirmed against what the API actually returned or stored.
- A release needs an API smoke or authorization regression pass.
- An OpenAPI spec changed and its impact must be analysed.

## Required inputs
- Target environment name (from `QA_PROJECT_CONFIG`, key `environments.<name>.api_base_url`). Default is `default_environment`. Never production.
- Contract source: OpenAPI file or URL, else code location (`repo_path`), else the story text.
- Auth: a reference (env var name or secret-store name) from `test_accounts` / `apps[].credential_ref`. Never a pasted secret.
- Scope: endpoints, roles, and whether mutations are authorized for this run.

## Dependencies
- `curl` and Python 3. Optional: PyYAML (YAML specs), Playwright (request context or in-page fetch), `jq`.
- `${QA_AGENT_HOME}/scripts/api/openapi_summary.py` (endpoint, auth and parameter inventory) and `${QA_AGENT_HOME}/scripts/api/api_smoke.sh` (read-only status checks, refuses production and non-GET by default).
- Reporting: skill `qa-reporting`.

## Supported platforms
Any HTTP API reachable from the machine. UI cross-verification applies to web (Playwright) and, via the app's network behavior, to mobile apps. No platform-specific tooling is required for the API itself.

## Workflow
1. Resolve config and environment. Stop if the target is flagged production or `production_restrictions.allow_writes` is false and the plan needs writes.
2. Build the contract inventory: run `python3 "${QA_AGENT_HOME}/scripts/api/openapi_summary.py" <spec>`; note endpoints without declared security. If there is no spec, derive the list from routes in code and mark it "derived, not contractual".
3. If sources disagree (spec vs code vs live), record the conflict. Do not adjust the expected result to match the implementation.
4. Design checks per endpoint, only as far as the scope needs:
   - Auth: no token, malformed token, expired token, wrong scheme gives 401 with a stable error shape.
   - Authorization/RBAC: each role against each endpoint; expected 200/403/404 per the matrix; check that hidden resources do not leak existence.
   - Tenant isolation: a resource id from tenant A requested with tenant B credentials must not be readable, listable, searchable or countable.
   - Status codes and headers: 200/201/204/400/401/403/404/409/422/429 as documented; content-type; cache and CORS headers when in scope.
   - Schema: response fields, types, nullability, enums, formats (date-time, uuid), required fields versus the spec; unexpected extra fields, especially sensitive ones.
   - CRUD lifecycle and idempotency: create, read, update, delete, re-delete, repeated PUT, repeated POST with an idempotency key.
   - Pagination, filtering, sorting: first/last/empty page, limit 0/1/max/max+1, negative or non-numeric values, stable order across pages, total count versus items, sort direction, unknown filter handling.
   - Boundaries and validation: empty, missing, null, min/max length, unicode, very large body, wrong types, duplicate unique values, injection-looking strings treated as data.
   - Error shape consistency: same envelope for every error class; no stack traces or internal ids.
   - Consistency: the same entity through list, detail, search and export shows the same values and counts.
5. Execute GETs first. For every mutation, require explicit authorization for this run, a non-production host, and a test-data prefix (for example `QA-<date>-`). Record each created id for cleanup.
6. For UI to API cross-verification: perform the UI action, capture the network call (Playwright `page.on("response")` or the browser devtools tool), compare request/response with what the UI showed and with a direct API read.
7. Clean up created data through the same API, only what this run created. Report anything that could not be removed.
8. Record each check as a result (PASSED, FAILED, BLOCKED, NOT TESTED, REQUIREMENT AMBIGUITY) with request, status, relevant response excerpt (secrets redacted) and evidence path. Hand off to `qa-reporting`.

### Request recipes
- curl with a token from the environment, without echoing it:
  `curl -sS -H "Authorization: Bearer ${API_TOKEN_QA_USER}" -w '\n%{http_code}\n' "$BASE/items?limit=5"`
- Playwright request context: `request.newContext({ baseURL, extraHTTPHeaders: { Authorization: \`Bearer ${process.env.API_TOKEN_QA_USER}\` } })`, then `await ctx.get('/items')`.
- In-page fetch (to reuse the browser session cookie): `await page.evaluate(async (u) => { const r = await fetch(u, { credentials: 'include' }); return { status: r.status, body: await r.json() }; }, url)`.
- Smoke: `"${QA_AGENT_HOME}/scripts/api/api_smoke.sh" --env qa --path /health --path /items=401`.

## Output format
A table per endpoint group: check, request (method and path, redacted), expected, actual status and key body fields, result, evidence ref. Followed by: conflicts between sources, assumptions, created/cleaned test data, blockers. Machine-readable results use the schema in `templates/results.schema.json`.

## Restrictions
- Read-only by default. Mutations (POST/PUT/PATCH/DELETE) only with explicit authorization in the current request, never on production, always with prefixed test data and cleanup.
- No load, fuzzing or brute-force beyond a handful of requests per check; respect rate limits (stop on 429 and report).
- Never print, store or commit tokens, passwords or full authorization headers; redact in evidence.
- Do not treat implementation behavior as the expected result without a contract or requirement saying so.
- Do not file defects or post to trackers from this skill; use `linear-integration` drafts.

## Example prompt
"Use api-testing on the qa environment for PROJ-123: verify the new GET /orders filters and that a user of tenant B cannot read tenant A orders. Read-only, token refs in the config."

## Known limitations
- Role matrices need one account per role; missing accounts become BLOCKED, not skipped silently.
- YAML specs need PyYAML for the helper script; convert to JSON otherwise.
- `api_smoke.sh` checks status codes only, not schemas.
- Time-dependent behaviors (token expiry, rate limits) are hard to test without cooperation from the environment owner.
