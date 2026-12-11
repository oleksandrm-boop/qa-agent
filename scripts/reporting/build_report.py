#!/usr/bin/env python3
"""Build md / csv / json / xlsx reports from a QA results JSON file.

Statistics are computed only from the data. A case without a status counts as
NOT TESTED, never as passed. Run with --help for usage.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import sys
from typing import Any

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _common as c  # noqa: E402

CASE_COLUMNS = [
    "id", "title", "priority", "type", "platform", "status", "validation_status",
    "environment", "executed_at", "acceptance_criteria", "defect_refs",
    "evidence_refs", "blocker",
]


def case_row(case: dict[str, Any]) -> dict[str, str]:
    row = {k: c.join(case.get(k)) for k in CASE_COLUMNS}
    row["status"] = c.case_status(case)
    return row


# ---------------------------------------------------------------- markdown
def build_md(data: dict[str, Any], stats: dict[str, Any], warnings: list[str]) -> str:
    rep = data["report"]
    env = data.get("environment", {})
    cases = data.get("test_cases", [])
    L: list[str] = [f"# {rep['title']}", ""]
    meta = [("Type", rep.get("type")), ("Project", rep.get("project")), ("Scope", rep.get("scope")),
            ("Author", rep.get("author")), ("Generated", rep.get("generated_at") or dt.date.today().isoformat())]
    for k, v in meta:
        if v:
            L.append(f"- **{k}:** {v}")
    L += ["", "## Executive summary", ""]
    L.append(f"- Test cases in scope: **{stats['total_cases']}**")
    L.append(f"- Executed: **{stats['executed']}**, not executed: **{stats['not_executed']}**")
    L.append(f"- Pass rate of executed: **{c.fmt_pct(stats['pass_rate_of_executed'])}**; "
             f"passed of all in scope: **{c.fmt_pct(stats['passed_of_total'])}**")
    if stats["acceptance_criteria_total"]:
        L.append(f"- Acceptance criteria: {stats['acceptance_criteria_covered']}/{stats['acceptance_criteria_total']} "
                 f"have at least one case; {stats['acceptance_criteria_all_passed']} have all linked cases passed")
    for note in rep.get("summary_notes", []):
        L.append(f"- {note}")
    L += ["", "| Status | Count |", "| --- | ---: |"]
    for s, n in stats["by_status"].items():
        L.append(f"| {s} | {n} |")
    if env:
        L += ["", "## Environment / device / build", "", "| Key | Value |", "| --- | --- |"]
        for k, v in env.items():
            L.append(f"| {c.md_escape(k)} | {c.md_escape(v)} |")
    L += ["", "## Test case results", "",
          "| ID | Title | Priority | Status | Defects | Evidence |", "| --- | --- | --- | --- | --- | --- |"]
    for case in cases:
        r = case_row(case)
        L.append(f"| {r['id']} | {c.md_escape(r['title'])} | {r['priority']} | {r['status']} | "
                 f"{c.md_escape(r['defect_refs'])} | {c.md_escape(r['evidence_refs'])} |")
    detail = [x for x in cases if x.get("steps") or x.get("actual") or x.get("expected")]
    if detail:
        L += ["", "## Case details"]
        for case in detail:
            L += ["", f"### {case['id']} {case['title']} ({c.case_status(case)})", ""]
            if case.get("preconditions"):
                L.append("**Preconditions:** " + c.join(case["preconditions"]))
                L.append("")
            for i, st in enumerate(case.get("steps", []), 1):
                line = f"{i}. {st['action']}"
                if st.get("expected"):
                    line += f"  \n   Expected: {st['expected']}"
                if st.get("actual"):
                    line += f"  \n   Actual: {st['actual']}"
                L.append(line)
            if case.get("expected"):
                L.append(f"\n**Expected:** {case['expected']}")
            if case.get("actual"):
                L.append(f"\n**Actual:** {case['actual']}")
    if data.get("acceptance_criteria"):
        L += ["", "## Acceptance criteria coverage", "", "| AC | Text | Cases | State |", "| --- | --- | --- | --- |"]
        for ac in data["acceptance_criteria"]:
            cov = stats["acceptance_criteria"][ac["id"]]
            L.append(f"| {ac['id']} | {c.md_escape(ac['text'])} | {c.join(cov['cases'], ', ')} | {cov['state']} |")
    if data.get("blockers"):
        L += ["", "## Blockers", ""]
        for b in data["blockers"]:
            L.append(f"- **{b['id']}**: {b['description']}" + (f" (needs: {b['needs']})" if b.get("needs") else ""))
    hist = [(x["id"], h) for x in cases for h in x.get("validation_history", [])]
    if hist:
        L += ["", "## Validation history", "", "| Case | Date | Validation status | Note |", "| --- | --- | --- | --- |"]
        for cid, h in hist:
            L.append(f"| {cid} | {h['date']} | {h['status']} | {c.md_escape(h.get('note', ''))} |")
    if warnings:
        L += ["", "## Data quality warnings", ""] + [f"- {w}" for w in warnings]
    L += ["", "---", "Statistics are computed from the input data only. NOT TESTED is not PASSED.", ""]
    return "\n".join(L)


# --------------------------------------------------------------------- csv
def write_csv(data: dict[str, Any], stats: dict[str, Any], base: str) -> list[str]:
    cases = data.get("test_cases", [])
    main = base + ".csv"
    with open(main, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=CASE_COLUMNS + ["expected", "actual"])
        w.writeheader()
        for case in cases:
            row = case_row(case)
            row["expected"] = case.get("expected", "")
            row["actual"] = case.get("actual", "")
            w.writerow(row)
    summ = base + ".summary.csv"
    with open(summ, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["metric", "value"])
        for k in ("total_cases", "executed", "not_executed", "acceptance_criteria_total",
                  "acceptance_criteria_covered", "acceptance_criteria_all_passed"):
            w.writerow([k, stats[k]])
        w.writerow(["pass_rate_of_executed", c.fmt_pct(stats["pass_rate_of_executed"])])
        w.writerow(["passed_of_total", c.fmt_pct(stats["passed_of_total"])])
        for s, n in stats["by_status"].items():
            w.writerow([f"status:{s}", n])
    return [main, summ]


# -------------------------------------------------------------------- xlsx
def write_xlsx(data: dict[str, Any], stats: dict[str, Any], warnings: list[str], path: str) -> list[str]:
    try:
        from openpyxl import Workbook
        from openpyxl.styles import Alignment, Font, PatternFill
    except ImportError:
        sys.exit("error: xlsx output needs openpyxl (pip install -r scripts/reporting/requirements.txt)")
    rep = data["report"]
    cases = data.get("test_cases", [])
    wb = Workbook()
    head_font = Font(bold=True, color="FFFFFF")
    head_fill = PatternFill("solid", fgColor="305496")
    status_fill = {"PASSED": "C6EFCE", "FAILED": "FFC7CE", "BLOCKED": "FFEB9C", "NOT TESTED": "D9D9D9"}

    def sheet(title: str, header: list[str], rows: list[list[Any]], first: bool = False):
        ws = wb.active if first else wb.create_sheet()
        ws.title = title[:31]
        ws.append(header)
        for cell in ws[1]:
            cell.font, cell.fill = head_font, head_fill
        for r in rows:
            ws.append(r)
        for col in ws.columns:
            width = max(len(str(cell.value or "")) for cell in col)
            ws.column_dimensions[col[0].column_letter].width = min(max(10, width + 2), 60)
        for row in ws.iter_rows(min_row=2):
            for cell in row:
                cell.alignment = Alignment(wrap_text=True, vertical="top")
        ws.freeze_panes = "A2"
        return ws

    summary = [["Title", rep["title"]], ["Type", rep.get("type", "")], ["Project", rep.get("project", "")],
               ["Scope", rep.get("scope", "")], ["Generated", rep.get("generated_at") or dt.date.today().isoformat()],
               ["Total cases", stats["total_cases"]], ["Executed", stats["executed"]],
               ["Not executed", stats["not_executed"]],
               ["Pass rate of executed", c.fmt_pct(stats["pass_rate_of_executed"])],
               ["Passed of total", c.fmt_pct(stats["passed_of_total"])]]
    summary += [[f"Status: {s}", n] for s, n in stats["by_status"].items()]
    summary += [["Note", n] for n in rep.get("summary_notes", [])]
    sheet("Executive Summary", ["Metric", "Value"], summary, first=True)

    sheet("Test Case Inventory", CASE_COLUMNS[:5] + ["validation_status"], [
        [case_row(x)[k] for k in CASE_COLUMNS[:5] + ["validation_status"]] for x in cases])
    sheet("Acceptance Criteria", ["AC", "Text", "Source", "Linked cases", "State"], [
        [a["id"], a["text"], a.get("source", ""), c.join(stats["acceptance_criteria"][a["id"]]["cases"], ", "),
         stats["acceptance_criteria"][a["id"]]["state"]] for a in data.get("acceptance_criteria", [])])
    sheet("Preconditions", ["Case", "Preconditions"], [[x["id"], c.join(x.get("preconditions"), "\n")] for x in cases])
    sheet("Steps", ["Case", "#", "Action", "Expected", "Step status"], [
        [x["id"], i, s["action"], s.get("expected", ""), s.get("status", "")]
        for x in cases for i, s in enumerate(x.get("steps", []), 1)])
    sheet("Expected", ["Case", "Expected result"], [[x["id"], x.get("expected", "")] for x in cases])
    sheet("Actual", ["Case", "Actual result", "Executed at"], [[x["id"], x.get("actual", ""), x.get("executed_at", "")] for x in cases])
    ws = sheet("Execution Status", ["Case", "Title", "Status", "Validation status"],
               [[x["id"], x["title"], c.case_status(x), x.get("validation_status", "")] for x in cases])
    for row in ws.iter_rows(min_row=2):
        color = status_fill.get(row[2].value)
        if color:
            row[2].fill = PatternFill("solid", fgColor=color)
    sheet("Env-Device-Build", ["Key", "Value"], [[k, v] for k, v in data.get("environment", {}).items()]
          + [[f"case {x['id']}", x["environment"]] for x in cases if x.get("environment")])
    sheet("Priority", ["Priority", "Status", "Count"], [
        [p, s, n] for p, cnt in stats["by_priority"].items() for s, n in cnt.items()])
    sheet("Defects", ["Case", "Defect refs"], [[x["id"], c.join(x.get("defect_refs"))] for x in cases if x.get("defect_refs")])
    sheet("Evidence", ["Case", "Evidence refs"], [[x["id"], c.join(x.get("evidence_refs"))] for x in cases if x.get("evidence_refs")])
    sheet("Blockers", ["ID", "Description", "Affects", "Needs"], [
        [b["id"], b["description"], c.join(b.get("affects"), ", "), b.get("needs", "")] for b in data.get("blockers", [])]
        + [[f"case {x['id']}", x["blocker"], x["id"], ""] for x in cases if x.get("blocker")])
    cov = [["Total cases", stats["total_cases"]], ["Executed", stats["executed"]],
           ["ACs total", stats["acceptance_criteria_total"]], ["ACs with a case", stats["acceptance_criteria_covered"]],
           ["ACs with all cases passed", stats["acceptance_criteria_all_passed"]]]
    sheet("Coverage statistics", ["Metric", "Value"], cov)
    sheet("Validation history", ["Case", "Date", "Validation status", "Note"], [
        [x["id"], h["date"], h["status"], h.get("note", "")] for x in cases for h in x.get("validation_history", [])])
    if warnings:
        sheet("Data quality warnings", ["Warning"], [[w] for w in warnings])
    wb.save(path)
    return [path]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--input", required=True, help="results JSON (see templates/results.schema.json)")
    ap.add_argument("--format", default="md", help="comma list of: md,csv,json,xlsx (default md)")
    ap.add_argument("--output-dir", default=".", help="directory for output files (created if missing)")
    ap.add_argument("--name", help="output base name (default: input file name without extension)")
    ap.add_argument("--stdout", action="store_true", help="print the md report to stdout instead of writing md")
    ap.add_argument("--dry-run", action="store_true", help="compute and print what would be written, write nothing")
    args = ap.parse_args()

    data = c.load_results(args.input)
    if "report" not in data or "test_cases" not in data:
        sys.exit("error: input must contain 'report' and 'test_cases' (run validate_results_schema.py)")
    stats = c.compute_stats(data)
    warnings = c.data_warnings(data)
    fmts = [f.strip().lower() for f in args.format.split(",") if f.strip()]
    bad = [f for f in fmts if f not in ("md", "csv", "json", "xlsx")]
    if bad:
        sys.exit(f"error: unsupported format(s): {', '.join(bad)}")
    base = os.path.join(args.output_dir, args.name or os.path.splitext(os.path.basename(args.input))[0])

    if args.dry_run:
        print(f"would write formats {fmts} to base path {base}")
        print(json.dumps({k: v for k, v in stats.items() if k != "acceptance_criteria"}, indent=2))
        for w in warnings:
            print(f"warning: {w}")
        return 0
    if args.stdout and "md" in fmts:
        print(build_md(data, stats, warnings))
        fmts.remove("md")
    os.makedirs(args.output_dir, exist_ok=True)
    written: list[str] = []
    if "md" in fmts:
        with open(base + ".md", "w", encoding="utf-8") as fh:
            fh.write(build_md(data, stats, warnings))
        written.append(base + ".md")
    if "csv" in fmts:
        written += write_csv(data, stats, base)
    if "json" in fmts:
        with open(base + ".stats.json", "w", encoding="utf-8") as fh:
            json.dump({"statistics": stats, "warnings": warnings}, fh, indent=2)
        written.append(base + ".stats.json")
    if "xlsx" in fmts:
        written += write_xlsx(data, stats, warnings, base + ".xlsx")
    for p in written:
        print(f"wrote {p}")
    for w in warnings:
        print(f"warning: {w}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
