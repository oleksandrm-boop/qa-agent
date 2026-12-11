"""Shared helpers for the reporting scripts (stdlib only)."""
from __future__ import annotations

import json
import sys
from collections import Counter, OrderedDict
from typing import Any

EXEC_STATUSES = [
    "PASSED", "FAILED", "REPRODUCED", "NOT REPRODUCED", "NEEDS RETEST",
    "BLOCKED", "NOT TESTED", "PARTIALLY IMPLEMENTED", "REQUIREMENT AMBIGUITY",
]
VALIDATION_STATUSES = [
    "VERIFIED", "PARTIAL", "NOT-VERIFIABLE", "REQUIREMENTS-VERIFIED",
    "NEEDS-CORRECTION", "NEEDS-CLARIFICATION",
]
DEFAULT_STATUS = "NOT TESTED"  # a missing status is never treated as passed


def load_results(path: str) -> dict[str, Any]:
    try:
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)
    except FileNotFoundError:
        sys.exit(f"error: input file not found: {path}")
    except json.JSONDecodeError as exc:
        sys.exit(f"error: {path} is not valid JSON: {exc}")


def case_status(case: dict[str, Any]) -> str:
    return case.get("status") or DEFAULT_STATUS


def compute_stats(data: dict[str, Any]) -> dict[str, Any]:
    """Compute statistics strictly from the data. Nothing is inferred."""
    cases = data.get("test_cases", [])
    counts: Counter[str] = Counter(case_status(c) for c in cases)
    total = len(cases)
    not_tested = counts.get("NOT TESTED", 0)
    executed = total - not_tested
    passed = counts.get("PASSED", 0)
    by_priority: dict[str, Counter[str]] = {}
    for c in cases:
        by_priority.setdefault(c.get("priority", "unspecified"), Counter())[case_status(c)] += 1

    acs = data.get("acceptance_criteria", [])
    ac_ids = [a["id"] for a in acs]
    ac_links: dict[str, list[dict[str, Any]]] = {i: [] for i in ac_ids}
    unknown_refs: set[str] = set()
    for c in cases:
        for ref in c.get("acceptance_criteria", []):
            if ref in ac_links:
                ac_links[ref].append(c)
            else:
                unknown_refs.add(ref)
    ac_cov = OrderedDict()
    for ac_id in ac_ids:
        linked = ac_links[ac_id]
        sts = [case_status(c) for c in linked]
        if not linked:
            state = "NO COVERAGE"
        elif all(s == "PASSED" for s in sts):
            state = "ALL PASSED"
        elif any(s == "FAILED" for s in sts):
            state = "HAS FAILURE"
        elif all(s == "NOT TESTED" for s in sts):
            state = "NOT EXECUTED"
        else:
            state = "INCOMPLETE"
        ac_cov[ac_id] = {"cases": [c["id"] for c in linked], "state": state}

    return {
        "total_cases": total,
        "executed": executed,
        "not_executed": not_tested,
        "by_status": {s: counts.get(s, 0) for s in EXEC_STATUSES if counts.get(s, 0)},
        "pass_rate_of_executed": (round(100.0 * passed / executed, 1) if executed else None),
        "passed_of_total": (round(100.0 * passed / total, 1) if total else None),
        "by_priority": {p: dict(c) for p, c in by_priority.items()},
        "acceptance_criteria_total": len(ac_ids),
        "acceptance_criteria_covered": sum(1 for v in ac_cov.values() if v["cases"]),
        "acceptance_criteria_all_passed": sum(1 for v in ac_cov.values() if v["state"] == "ALL PASSED"),
        "acceptance_criteria": ac_cov,
        "unknown_ac_refs": sorted(unknown_refs),
    }


def data_warnings(data: dict[str, Any]) -> list[str]:
    """Honesty checks: surface suspicious data instead of hiding it."""
    out: list[str] = []
    for c in data.get("test_cases", []):
        cid = c.get("id", "?")
        st = case_status(c)
        if "status" not in c:
            out.append(f"{cid}: no status given, counted as NOT TESTED")
        if st == "PASSED" and not c.get("evidence_refs"):
            out.append(f"{cid}: PASSED without evidence_refs")
        if st == "PASSED" and not c.get("actual"):
            out.append(f"{cid}: PASSED without an actual result")
        if st == "FAILED" and not c.get("defect_refs"):
            out.append(f"{cid}: FAILED without a defect reference")
        if st == "BLOCKED" and not c.get("blocker"):
            out.append(f"{cid}: BLOCKED without a blocker description")
        if st == "NOT TESTED" and c.get("actual"):
            out.append(f"{cid}: NOT TESTED but has an actual result, check the status")
    return out


def fmt_pct(value: Any) -> str:
    return "n/a" if value is None else f"{value}%"


def md_escape(text: Any) -> str:
    return str(text if text is not None else "").replace("|", "\\|").replace("\n", "<br>")


def join(values: Any, sep: str = "; ") -> str:
    if not values:
        return ""
    if isinstance(values, (list, tuple)):
        return sep.join(str(v) for v in values)
    return str(values)
