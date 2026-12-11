# Architecture

The framework has four layers. Each layer only depends on the one below it.

```
                           user request
                                |
                      +---------v----------+
   Orchestration      |   qa-orchestrator  |  reads config, enforces safety defaults
                      +---------+----------+
            +-------+-----------+-----------+--------+---------+
            |       |           |           |        |         |
   Agents   | req-  | web-qa    | api-qa    | ios-qa | android | regression-qa
            | analyst           |           |        | -qa     | demo-video
            |       |           |           |        |         | qa-reporter
            v       v           v           v        v         v
   Skills   requirements-  web-testing  api-testing  ios-device-  android-device-   regression-testing
            analysis       demo-record  qa-reporting testing      testing           demo-recording
            design-valid.  ...          github-anal. ...          ...               video-instructions
            |       |           |           |        |         |
            v       v           v           v        v         v
   Scripts  setup/  web/        api/        ios/     android/  reporting/  video/
   + templates/ + config/ + examples/

   Integrations (via MCP or git, read-only by default):  Linear | QA Sphere | GitHub
   Configuration:  QA_PROJECT_CONFIG  ->  qa.project.yaml
```

```mermaid
flowchart TD
  U[User request] --> O[qa-orchestrator]
  C[(qa.project.yaml)] --> O
  O --> RA[requirements-analyst]
  O --> W[web-qa]
  O --> A[api-qa]
  O --> I[ios-qa]
  O --> D[android-qa]
  O --> R[regression-qa]
  O --> V[demo-video]
  O --> Q[qa-reporter]
  W --> SW[web-testing] --> SCW[scripts/web]
  A --> SA[api-testing] --> SCA[scripts/api]
  I --> SI[ios-device-testing] --> SCI[scripts/ios]
  D --> SD[android-device-testing] --> SCD[scripts/android]
  R --> SR[regression-testing] --> SCR[scripts/reporting]
  V --> SV[demo-recording / video-instructions] --> SCV[scripts/video]
  Q --> SQ[qa-reporting] --> SCR
```

## Orchestrator, agents, skills

- A **skill** (`.claude/skills/<name>/SKILL.md`) holds the methodology: purpose, workflow, output format, restrictions.
- An **agent** (`.claude/agents/<name>.md`) is a role with a tool allow-list and default model. It loads one or more skills.
- The **orchestrator** does not execute tests itself. It turns the request into a plan, delegates with a brief (scope, environment, accounts by reference, expected-results source, evidence requirements, restrictions), reviews evidence, and downgrades claims lacking evidence to NOT TESTED or BLOCKED.
- **Scripts** are deterministic helpers. They hold no policy; policy lives in skills and config.

## Configuration loading

1. The path comes from `QA_PROJECT_CONFIG`, default `./qa.project.yaml`.
2. `scripts/setup/load_config.py` validates it: required keys `project`, `environments`, `apps`; `default_environment` must exist and must not be flagged `production`; app types limited to `web|ios|android|api`; integration modes limited to `read-only|write`; secret-looking literal values are rejected (credentials are variable names).
3. Skills read the same file through Claude Code: environment URLs, app list and roles, integration modes, `allowed_writes`, `production_restrictions`, `output_dirs`, `recording`.
4. Scripts take what they need from the config or environment: `run_scenario.cjs` (web URLs, evidence dir; JSON directly, YAML via the `yaml` package), `api_smoke.sh` (`environments.<env>.api_base_url`, or `QA_API_BASE_URL`; YAML needs PyYAML), mobile scripts from environment variables (`ANDROID_SERIAL`, `APP_PACKAGE`, `IOS_QA_UDID`, ...).
5. Environment variables always supply secrets; the config only names them.

## Data flow of a story run
ticket (read-only MCP) -> `requirements-analysis` -> checklist -> platform agent -> evidence in `output_dirs.evidence` -> results JSON (`templates/results.schema.json`) -> `qa-reporting` scripts -> report in `output_dirs.reports` -> drafts shown to the user -> optional approved writes.

## Design decisions
- Everything is data-driven by one config; nothing product-specific lives in the repo.
- Safety is layered: config default (read-only), skill restrictions, agent tool allow-lists, user approval per write.
- Hardware setup is documented, never automated by the framework (no service installation, no WebDriverAgent signing).
