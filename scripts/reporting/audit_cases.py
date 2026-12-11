#!/usr/bin/env python3
"""Audit exported test cases (JSON or CSV) for quality problems.

Checks: empty fields, vague titles, missing preconditions/expected results,
duplicate titles, tag consistency. Read-only: never modifies the input.
"""
import argparse
import csv
import json
import re
import sys
from collections import defaultdict

VAGUE = re.compile(
    r"^(test|check|verify|validate)?\s*(the\s+)?"
    r"(login|logout|page|screen|app|feature|form|button|api|flow|works?|ui|test\s*\d*)?\s*$",
    re.I,
)
VAGUE_WORDS = {"test", "check", "works", "misc", "stuff", "tbd", "todo", "new case", "untitled"}
DEFAULT_FIELDS = {
    "id": "id", "title": "title", "preconditions": "preconditions",
    "steps": "steps", "expected": "expected", "tags": "tags", "priority": "priority",
}


def load(path, delimiter):
    if path.lower().endswith(".json"):
        with open(path, encoding="utf-8") as fh:
            data = json.load(fh)
        if isinstance(data, dict):
            data = data.get("cases") or data.get("test_cases") or []
        return data
    with open(path, encoding="utf-8", newline="") as fh:
        return list(csv.DictReader(fh, delimiter=delimiter))


def as_text(value):
    if value is None:
        return ""
    if isinstance(value, (list, tuple)):
        return "\n".join(as_text(v) for v in value)
    if isinstance(value, dict):
        return " ".join(as_text(v) for v in value.values())
    return str(value).strip()


def tag_list(value):
    if isinstance(value, list):
        return [as_text(t) for t in value if as_text(t)]
    return [t.strip() for t in re.split(r"[;,|]", as_text(value)) if t.strip()]


def norm(text):
    return re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()


def audit(cases, f, tag_set):
    findings = []

    def add(case_id, rule, msg):
        findings.append({"case": case_id, "rule": rule, "message": msg})

    titles = defaultdict(list)
    tag_forms = defaultdict(set)
    for idx, case in enumerate(cases, 1):
        cid = as_text(case.get(f["id"])) or f"row-{idx}"
        title = as_text(case.get(f["title"]))
        pre = as_text(case.get(f["preconditions"]))
        exp = as_text(case.get(f["expected"]))
        steps = case.get(f["steps"])
        tags = tag_list(case.get(f["tags"]))

        if not title:
            add(cid, "empty-title", "title is empty")
        else:
            titles[norm(title)].append(cid)
            words = norm(title).split()
            if len(words) < 3 or norm(title) in VAGUE_WORDS or VAGUE.match(title):
                add(cid, "vague-title", f"title is vague or too short: '{title}'")
        if not pre:
            add(cid, "missing-preconditions", "no preconditions")
        if not as_text(steps):
            add(cid, "empty-steps", "no steps")
        else:
            if isinstance(steps, list):
                for n, st in enumerate(steps, 1):
                    if isinstance(st, dict):
                        se = as_text(st.get("expected") or st.get("expected_result"))
                        if not se and n == len(steps) and not exp:
                            add(cid, "missing-expected", f"step {n} has no expected result")
                        elif not se:
                            add(cid, "step-without-expected", f"step {n} has no expected result")
        if not exp and not (isinstance(steps, list) and any(
                isinstance(s, dict) and as_text(s.get("expected") or s.get("expected_result")) for s in steps)):
            add(cid, "missing-expected", "no expected result anywhere in the case")
        if not as_text(case.get(f["priority"])):
            add(cid, "missing-priority", "no priority")
        if not tags:
            add(cid, "missing-tags", "no tags")
        for t in tags:
            tag_forms[norm(t)].add(t)
            if tag_set and t not in tag_set:
                add(cid, "unknown-tag", f"tag '{t}' not in allowed tag set")

    for key, ids in titles.items():
        if len(ids) > 1:
            findings.append({"case": ", ".join(ids), "rule": "duplicate-title",
                             "message": f"{len(ids)} cases share the normalized title '{key}'"})
    for key, forms in tag_forms.items():
        if len(forms) > 1:
            findings.append({"case": "(library)", "rule": "tag-inconsistency",
                             "message": "inconsistent tag spellings: " + ", ".join(sorted(forms))})
    return findings


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("input", help="JSON (list or {cases:[...]}) or CSV file of test cases")
    p.add_argument("--format", choices=["md", "json", "csv"], default="md")
    p.add_argument("--delimiter", default=",", help="CSV delimiter (default ',')")
    p.add_argument("--allowed-tags", default="", help="comma-separated allowed tag set")
    for k, v in DEFAULT_FIELDS.items():
        p.add_argument(f"--{k}-field", default=v, help=f"column/key for {k} (default '{v}')")
    p.add_argument("--fail-on-findings", action="store_true", help="exit 1 if any finding")
    a = p.parse_args()
    fields = {k: getattr(a, f"{k}_field") for k in DEFAULT_FIELDS}
    cases = load(a.input, a.delimiter)
    tag_set = {t.strip() for t in a.allowed_tags.split(",") if t.strip()}
    findings = audit(cases, fields, tag_set)

    if a.format == "json":
        json.dump({"cases": len(cases), "findings": findings}, sys.stdout, indent=2)
        print()
    elif a.format == "csv":
        w = csv.DictWriter(sys.stdout, fieldnames=["case", "rule", "message"])
        w.writeheader()
        w.writerows(findings)
    else:
        print(f"# Case audit\n\nCases: {len(cases)} | Findings: {len(findings)}\n")
        by_rule = defaultdict(int)
        for fd in findings:
            by_rule[fd["rule"]] += 1
        print("| Rule | Count |\n|---|---|")
        for r, n in sorted(by_rule.items()):
            print(f"| {r} | {n} |")
        print("\n| Case | Rule | Message |\n|---|---|---|")
        for fd in findings:
            print(f"| {fd['case']} | {fd['rule']} | {fd['message'].replace('|', '/')} |")
    return 1 if (a.fail_on_findings and findings) else 0


if __name__ == "__main__":
    sys.exit(main())
