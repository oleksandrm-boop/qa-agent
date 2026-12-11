#!/usr/bin/env python3
"""Summarise an OpenAPI 3.x / Swagger 2 document: endpoints, auth, parameters.

Input is JSON (stdlib) or YAML (only if PyYAML is installed). Output is a
markdown table or JSON. Read-only: the script never calls the API.
"""
from __future__ import annotations

import argparse
import json
import sys

METHODS = ("get", "put", "post", "delete", "patch", "head", "options")


def load(path: str) -> dict:
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    if path.lower().endswith((".yaml", ".yml")):
        try:
            import yaml  # type: ignore
        except ImportError:
            sys.exit("error: YAML input needs PyYAML (pip install pyyaml), or convert the spec to JSON")
        return yaml.safe_load(text)
    try:
        return json.loads(text)
    except json.JSONDecodeError as exc:
        sys.exit(f"error: not valid JSON ({exc}); for YAML use a .yaml/.yml extension")


def resolve(spec: dict, obj: dict) -> dict:
    ref = obj.get("$ref") if isinstance(obj, dict) else None
    if ref and ref.startswith("#/"):
        cur = spec
        for part in ref[2:].split("/"):
            cur = cur.get(part.replace("~1", "/").replace("~0", "~"), {})
        return cur
    return obj


def summarise(spec: dict) -> dict:
    global_sec = spec.get("security", [])
    schemes = (spec.get("components", {}) or {}).get("securitySchemes", {}) or spec.get("securityDefinitions", {})
    rows = []
    for path, item in (spec.get("paths") or {}).items():
        shared = [resolve(spec, p) for p in item.get("parameters", [])]
        for m in METHODS:
            op = item.get(m)
            if not op:
                continue
            params = shared + [resolve(spec, p) for p in op.get("parameters", [])]
            sec = op.get("security", global_sec)
            auth = sorted({k for req in sec for k in req}) if sec else []
            body = op.get("requestBody")
            rows.append({
                "method": m.upper(), "path": path, "operationId": op.get("operationId", ""),
                "auth": auth or ["none declared"],
                "path_params": [p["name"] for p in params if p.get("in") == "path"],
                "query_params": [p["name"] + ("*" if p.get("required") else "") for p in params if p.get("in") == "query"],
                "has_body": bool(body) or any(p.get("in") == "body" for p in params),
                "responses": sorted((op.get("responses") or {}).keys()),
                "deprecated": bool(op.get("deprecated")),
            })
    servers = [s.get("url") for s in spec.get("servers", [])] or ([spec["host"]] if "host" in spec else [])
    return {"title": (spec.get("info") or {}).get("title", ""), "version": (spec.get("info") or {}).get("version", ""),
            "servers": servers, "security_schemes": {k: v.get("type", "") for k, v in schemes.items()},
            "endpoint_count": len(rows), "endpoints": rows}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("spec", help="OpenAPI file (.json, or .yaml/.yml with PyYAML)")
    ap.add_argument("--format", choices=["md", "json"], default="md")
    ap.add_argument("--only-unauthenticated", action="store_true", help="list only operations with no declared security")
    args = ap.parse_args()
    s = summarise(load(args.spec))
    if args.only_unauthenticated:
        s["endpoints"] = [e for e in s["endpoints"] if e["auth"] == ["none declared"]]
    if args.format == "json":
        print(json.dumps(s, indent=2))
        return 0
    print(f"# {s['title']} {s['version']}".strip())
    print(f"\nServers: {', '.join(s['servers']) or 'not declared'}")
    print(f"Security schemes: {', '.join(f'{k} ({v})' for k, v in s['security_schemes'].items()) or 'none declared'}")
    print(f"Endpoints shown: {len(s['endpoints'])} of {s['endpoint_count']}\n")
    print("| Method | Path | Auth | Path params | Query params (*=required) | Body | Responses |")
    print("| --- | --- | --- | --- | --- | --- | --- |")
    for e in s["endpoints"]:
        print(f"| {e['method']}{' (deprecated)' if e['deprecated'] else ''} | `{e['path']}` | {', '.join(e['auth'])} | "
              f"{', '.join(e['path_params'])} | {', '.join(e['query_params'])} | {'yes' if e['has_body'] else ''} | "
              f"{', '.join(e['responses'])} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
