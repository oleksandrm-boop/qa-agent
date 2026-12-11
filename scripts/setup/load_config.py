#!/usr/bin/env python3
"""Load, validate and summarise a QA project config (YAML needs PyYAML; JSON always works).

Usage: load_config.py [PATH] [--json]
PATH defaults to $QA_PROJECT_CONFIG or ./qa.project.yaml. Exits 1 on validation errors.
Credentials must be references (environment variable names); literal secrets are rejected.
"""
import json, os, re, sys

SECRET_KEYS = re.compile(r"(password|passwd|secret|token|api[_-]?key)$", re.I)
APP_TYPES = {"web", "ios", "android", "api"}
MODES = {"read-only", "write"}


def load(path):
    text = open(path, encoding="utf-8").read()
    if path.endswith(".json"):
        return json.loads(text)
    try:
        import yaml
    except ImportError:
        sys.exit("PyYAML is required for YAML configs (pip install pyyaml) or use a .json config.")
    return yaml.safe_load(text)


def walk(node, trail=""):
    if isinstance(node, dict):
        for k, v in node.items():
            yield from walk(v, f"{trail}.{k}")
            if isinstance(v, str) and SECRET_KEYS.search(str(k)) and not str(k).endswith("_env") and v and not v.isupper():
                yield (f"{trail}.{k}", v)


def validate(cfg):
    errs = []
    for k in ("project", "environments", "apps"):
        if k not in cfg:
            errs.append(f"missing top-level key: {k}")
    envs = cfg.get("environments", {})
    default = cfg.get("project", {}).get("default_environment")
    if default and default not in envs:
        errs.append(f"default_environment '{default}' is not defined in environments")
    if default and envs.get(default, {}).get("production"):
        errs.append("default_environment must not be a production environment")
    for a in cfg.get("apps", []):
        if a.get("type") not in APP_TYPES:
            errs.append(f"app '{a.get('name')}': type must be one of {sorted(APP_TYPES)}")
        if a.get("type") == "web" and a.get("url_ref") and default:
            if a["url_ref"] not in envs.get(default, {}).get("web_urls", {}):
                errs.append(f"app '{a['name']}': url_ref '{a['url_ref']}' missing in environments.{default}.web_urls")
    for name, i in (cfg.get("integrations") or {}).items():
        if i.get("mode", "read-only") not in MODES:
            errs.append(f"integration {name}: mode must be read-only or write")
    for path, _ in walk(cfg):
        errs.append(f"literal secret-looking value at {path}: use an environment variable reference")
    return errs


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else os.environ.get("QA_PROJECT_CONFIG", "qa.project.yaml")
    if not os.path.exists(path):
        sys.exit(f"config not found: {path} (copy templates/project-config.example.yaml)")
    cfg = load(path)
    errs = validate(cfg)
    if "--json" in sys.argv:
        print(json.dumps({"path": path, "errors": errs, "config": cfg}, indent=2))
    else:
        envs = ", ".join(cfg.get("environments", {}))
        print(f"project: {cfg['project'].get('name')} | default env: {cfg['project'].get('default_environment')} | environments: {envs}")
        for a in cfg.get("apps", []):
            print(f"  app {a.get('name')}: {a.get('type')}")
        print("allowed writes:", cfg.get("allowed_writes") or "none (read-only)")
        for e in errs:
            print("ERROR:", e)
        if not errs:
            print("config OK")
    sys.exit(1 if errs else 0)


if __name__ == "__main__":
    main()
