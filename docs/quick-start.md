# Quick start

1. Clone the framework and set `export QA_AGENT_HOME="$PWD"` from its root.
2. `bash scripts/setup/doctor.sh` to see which tools are present; `bash scripts/setup/smoke.sh` to self-check.
3. In your project: `bash "$QA_AGENT_HOME/scripts/setup/init_project.sh" --target . --example web-only`, then edit `qa.project.yaml`.
4. Export the credential variables the config references (names only in the file).
5. `python3 "$QA_AGENT_HOME/scripts/setup/load_config.py" qa.project.yaml` must print `config OK`.
6. `bash "$QA_AGENT_HOME/scripts/setup/install.sh" --scope project --target .` to link the skills and agents into the project's `.claude/`.
7. Start Claude Code in the project and ask: "Use qa-orchestrator: test PROJ-123 in qa. No tracker writes."

Longer version: [getting-started.md](getting-started.md). Per-platform setup: [web-setup.md](web-setup.md), [android-setup.md](android-setup.md), [ios-setup.md](ios-setup.md).
