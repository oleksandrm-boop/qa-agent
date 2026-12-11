#!/usr/bin/env python3
"""Check that relative Markdown links in the repository resolve.

Usage: check_links.py [ROOT]
ROOT defaults to the repository root (two levels above this script). Checks inline links
and image links to files; ignores http(s)/mailto links, pure anchors, and anything under
node_modules or .git. For `file#anchor` links the anchor is checked against the headings of
the target Markdown file (GitHub-style slugs). Exits 1 if any link is broken.
"""
import os
import re
import sys

LINK = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
SKIP_DIRS = {"node_modules", ".git", "__pycache__", ".venv", "venv"}


def slug(heading):
    s = re.sub(r"[`*_]", "", heading.strip().lower())
    s = re.sub(r"[^\w\- ]", "", s)
    return s.replace(" ", "-")


def anchors(path):
    out = set()
    in_code = False
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if line.lstrip().startswith("```"):
                in_code = not in_code
            m = None if in_code else re.match(r"#{1,6}\s+(.*)", line)
            if m:
                out.add(slug(m.group(1)))
    return out


def main():
    if "--help" in sys.argv or "-h" in sys.argv:
        print(__doc__)
        return 0
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", ".."))
    bad = checked = 0
    for dirpath, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in files:
            if not name.endswith(".md"):
                continue
            src = os.path.join(dirpath, name)
            in_code = False
            with open(src, encoding="utf-8") as fh:
                for n, line in enumerate(fh, 1):
                    if line.lstrip().startswith("```"):
                        in_code = not in_code
                        continue
                    if in_code:
                        continue
                    for target in LINK.findall(re.sub(r"`[^`]*`", "", line)):
                        if re.match(r"(https?:|mailto:|#)", target) or target.startswith("<"):
                            if target.startswith("#"):
                                checked += 1
                                if target[1:] not in anchors(src):
                                    print(f"{os.path.relpath(src, root)}:{n}: missing anchor {target}")
                                    bad += 1
                            continue
                        path, _, frag = target.partition("#")
                        dest = os.path.normpath(os.path.join(dirpath, path))
                        checked += 1
                        if not os.path.exists(dest):
                            print(f"{os.path.relpath(src, root)}:{n}: broken link {target}")
                            bad += 1
                        elif frag and dest.endswith(".md") and frag not in anchors(dest):
                            print(f"{os.path.relpath(src, root)}:{n}: missing anchor {target}")
                            bad += 1
    print(f"checked {checked} relative links, {bad} broken")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
