"""S1 static checks. Run from repo root: py -B <this file> <check>.

Each check prints a JSON list of problems; an empty list means pass.
Reads only the working tree; writes nothing.
"""
import glob
import json
import os
import re
import sys

LINK_FILES = [
    "legacy/web/src/arena/README.md", "legacy/web/src/ui/README.md",
    "legacy/web/tests/e2e/README.md", "legacy/web/tests/simulation/README.md",
    "src/Core/README.md", "src/Classic/README.md", "tests/README.md",
    "tests/GodotCore/coverage.md", "wf/workflows/common/code-map.md",
    "wf/workflows/testing.md", "PROJECT.md", "docs/combat-prototype.md",
]


def meta():
    rows = json.load(open("data/arena-balance-meta.json", encoding="utf-8"))["rows"]
    bad = [r["id"] for r in rows if not os.path.isfile(r["source_path"])]
    legacy = sum(r["source_path"].startswith("legacy/web/src/arena/") for r in rows)
    old = sum(r["source_path"].startswith("src/") for r in rows)
    if (len(rows), legacy, old) != (201, 141, 0):
        bad.append("rows=%d legacy=%d src=%d" % (len(rows), legacy, old))
    return bad


def resref():
    bad = []
    for path in glob.glob("src/**/*.gd", recursive=True) + glob.glob("tests/**/*.gd", recursive=True):
        text = open(path, encoding="utf-8").read()
        for ref in re.findall(r'"res://([^"]+\.(?:json|ts|md))"', text):
            if not os.path.isfile(ref):
                bad.append(path + " -> " + ref)
    return bad


def tsjson():
    bad, seen = [], 0
    for path in glob.glob("legacy/web/**/*.ts", recursive=True):
        if "node_modules" in path:
            continue
        text = open(path, encoding="utf-8").read()
        for ref in re.findall(r"from '([^']+\.json)'", text):
            seen += 1
            if not os.path.isfile(os.path.join(os.path.dirname(path), ref)):
                bad.append(path + " -> " + ref)
    if seen != 4:
        bad.append("json imports=%d, expected 4" % seen)
    return bad


def links():
    bad = []
    for path in LINK_FILES:
        if not os.path.isfile(path):
            bad.append("missing " + path)
            continue
        for number, line in enumerate(open(path, encoding="utf-8").read().splitlines(), 1):
            for target in re.findall(r"\]\(([^)#\s]+)", line):
                if re.match(r"^[a-z]+:", target):
                    continue
                if not os.path.exists(os.path.join(os.path.dirname(path), target)):
                    bad.append("%s:%d -> %s" % (path, number, target))
    return bad


CHECKS = {"meta": meta, "resref": resref, "tsjson": tsjson, "links": links}

if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in CHECKS:
        sys.exit("usage: s1-check.py " + "|".join(CHECKS))
    print(json.dumps(CHECKS[sys.argv[1]](), ensure_ascii=False))
