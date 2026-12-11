#!/usr/bin/env python3
"""Validate a QA results JSON file against templates/results.schema.json.

Uses a small built-in validator (type, required, enum, properties, items,
additionalProperties, minLength) so no third-party package is needed, then runs
semantic checks: unique ids, acceptance-criteria references, data-quality
warnings. Exit code 0 = valid, 1 = schema/semantic errors, 2 = usage/IO error.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
from typing import Any

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _common as c  # noqa: E402

TYPES = {"object": dict, "array": list, "string": str, "number": (int, float), "integer": int, "boolean": bool}


def validate(value: Any, schema: dict[str, Any], path: str, errors: list[str]) -> None:
    t = schema.get("type")
    if t:
        py = TYPES[t]
        if not isinstance(value, py) or (t in ("number", "integer") and isinstance(value, bool)):
            errors.append(f"{path}: expected {t}, got {type(value).__name__}")
            return
    if "enum" in schema and value not in schema["enum"]:
        errors.append(f"{path}: {value!r} not in {schema['enum']}")
    if isinstance(value, str) and len(value) < schema.get("minLength", 0):
        errors.append(f"{path}: string shorter than {schema['minLength']}")
    if isinstance(value, dict):
        for req in schema.get("required", []):
            if req not in value:
                errors.append(f"{path}: missing required property '{req}'")
        props = schema.get("properties", {})
        addl = schema.get("additionalProperties", True)
        for k, v in value.items():
            if k in props:
                validate(v, props[k], f"{path}.{k}", errors)
            elif addl is False:
                errors.append(f"{path}: unexpected property '{k}'")
            elif isinstance(addl, dict):
                validate(v, addl, f"{path}.{k}", errors)
    if isinstance(value, list) and "items" in schema:
        for i, item in enumerate(value):
            validate(item, schema["items"], f"{path}[{i}]", errors)


def semantic(data: dict[str, Any]) -> list[str]:
    errs: list[str] = []
    for key, label in (("test_cases", "test case"), ("acceptance_criteria", "acceptance criterion"), ("blockers", "blocker")):
        seen: set[str] = set()
        for item in data.get(key, []):
            i = item.get("id")
            if i in seen:
                errs.append(f"duplicate {label} id: {i}")
            seen.add(i)
    ac_ids = {a.get("id") for a in data.get("acceptance_criteria", [])}
    for case in data.get("test_cases", []):
        for ref in case.get("acceptance_criteria", []):
            if ac_ids and ref not in ac_ids:
                errs.append(f"{case.get('id')}: references unknown acceptance criterion {ref}")
    return errs


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("input", help="results JSON file")
    ap.add_argument("--schema", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                                                     "templates", "results.schema.json"))
    ap.add_argument("--strict", action="store_true", help="treat data-quality warnings as errors")
    args = ap.parse_args()
    try:
        with open(args.schema, encoding="utf-8") as fh:
            schema = json.load(fh)
    except OSError as exc:
        print(f"error: cannot read schema: {exc}", file=sys.stderr)
        return 2
    data = c.load_results(args.input)
    errors: list[str] = []
    validate(data, schema, "$", errors)
    if not errors:
        errors += semantic(data)
    warnings = c.data_warnings(data) if not errors else []
    for e in errors:
        print(f"ERROR: {e}")
    for w in warnings:
        print(f"WARNING: {w}")
    if errors or (args.strict and warnings):
        print(f"INVALID: {len(errors)} error(s), {len(warnings)} warning(s)")
        return 1
    print(f"OK: {args.input} is valid ({len(data.get('test_cases', []))} cases, {len(warnings)} warning(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main())
