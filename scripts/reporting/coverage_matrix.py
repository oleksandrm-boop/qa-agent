#!/usr/bin/env python3
"""Requirement / acceptance-criteria coverage matrix from a QA results JSON file.

Rows are acceptance criteria, columns are test cases. A cell shows the case
status when the case is linked to the criterion. Criteria with no linked case
are reported as gaps; cases that reference no (or an unknown) criterion are
reported as orphans.
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _common as c  # noqa: E402

ABBR = {"PASSED": "P", "FAILED": "F", "BLOCKED": "B", "NOT TESTED": "-", "NEEDS RETEST": "R",
        "REPRODUCED": "RP", "NOT REPRODUCED": "NR", "PARTIALLY IMPLEMENTED": "PI", "REQUIREMENT AMBIGUITY": "A"}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--input", required=True, help="results JSON")
    ap.add_argument("--format", default="md", choices=["md", "csv", "json"])
    ap.add_argument("--output", help="output file (default: stdout)")
    args = ap.parse_args()

    data = c.load_results(args.input)
    acs = data.get("acceptance_criteria", [])
    cases = data.get("test_cases", [])
    if not acs:
        sys.exit("error: no acceptance_criteria in input, nothing to map")
    stats = c.compute_stats(data)
    ac_ids = {a["id"] for a in acs}
    orphans = [x["id"] for x in cases if not any(r in ac_ids for r in x.get("acceptance_criteria", []))]
    gaps = [a["id"] for a in acs if not stats["acceptance_criteria"][a["id"]]["cases"]]

    matrix = []
    for a in acs:
        row = {"ac": a["id"], "text": a["text"], "state": stats["acceptance_criteria"][a["id"]]["state"], "cells": {}}
        for x in cases:
            if a["id"] in x.get("acceptance_criteria", []):
                row["cells"][x["id"]] = c.case_status(x)
        matrix.append(row)

    out = None
    if args.format == "json":
        out = json.dumps({"matrix": matrix, "gaps": gaps, "orphan_cases": orphans,
                          "unknown_ac_refs": stats["unknown_ac_refs"]}, indent=2)
    elif args.format == "csv":
        path = args.output
        fh = open(path, "w", newline="", encoding="utf-8") if path else sys.stdout
        w = csv.writer(fh)
        w.writerow(["AC", "Text", "State"] + [x["id"] for x in cases])
        for r in matrix:
            w.writerow([r["ac"], r["text"], r["state"]] + [r["cells"].get(x["id"], "") for x in cases])
        if path:
            fh.close()
            print(f"wrote {path}")
        return 0
    else:
        L = ["# Coverage matrix", "", "Legend: " + ", ".join(f"{v}={k}" for k, v in ABBR.items()), "",
             "| AC | State | " + " | ".join(x["id"] for x in cases) + " |",
             "| --- | --- | " + " | ".join("---" for _ in cases) + " |"]
        for r in matrix:
            cells = [ABBR.get(r["cells"].get(x["id"], ""), "") for x in cases]
            L.append(f"| {r['ac']} | {r['state']} | " + " | ".join(cells) + " |")
        L += ["", f"Criteria with no linked case: {', '.join(gaps) or 'none'}",
              f"Cases with no known criterion: {', '.join(orphans) or 'none'}"]
        if stats["unknown_ac_refs"]:
            L.append(f"Unknown criterion references: {', '.join(stats['unknown_ac_refs'])}")
        L.append("")
        out = "\n".join(L)
    if args.output:
        with open(args.output, "w", encoding="utf-8") as fh:
            fh.write(out)
        print(f"wrote {args.output}")
    else:
        print(out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
