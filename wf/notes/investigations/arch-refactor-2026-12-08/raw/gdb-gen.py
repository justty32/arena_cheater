import subprocess, re, json, sys
ROOT = r"C:\code\mine\arena_cheater"
OUT = ROOT + r"\wf\notes\investigations\arch-refactor-2026-12-08\gd-cards-ui.json"

def git(*a):
    return subprocess.run(["git", "-C", ROOT] + list(a), capture_output=True).stdout

files = [l for l in git("ls-files", "src/Godot/*.gd").decode().splitlines() if l]
D = {}  # per-file hand-written data
exec(open(ROOT + r"\wf\notes\investigations\arch-refactor-2026-12-08\raw\gdb-data.py", encoding="utf-8").read())

NODE_RE = re.compile(r"add_child\(|get_node|\bUI\.(add|button|label|meter)\(|Widgets\.(button|label)\(|\b_button\(|\b_label\(|\b_bar\(|reparent\(|add_item\(|add_radio")
NEW_RE = re.compile(r"\b([A-Z]\w+)\.new\(")
SKIP_NEW = {"Color", "Vector2", "Rect2", "Transform2D", "JSON", "Vector3", "TextParagraph", "Callable", "Image", "StyleBoxFlat", "Theme", "PackedVector2Array"}

def span_end(lines, i):
    depth = 0
    for j in range(i, len(lines)):
        for ch in lines[j]:
            if ch in "{[(":
                depth += 1
            elif ch in "}])":
                depth -= 1
        if depth <= 0:
            return j + 1
    return i + 1

rows = []
for f in files:
    raw = git("show", "HEAD:" + f)
    text = raw.decode("utf-8").replace("\r", "")
    lines = text.split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    nl = raw.count(b"\n")
    d = D[f.split("src/Godot/")[1]]
    ext = [l for l in lines if l.startswith("extends")]
    funcs, sigs, conns, consts, deps, nodes = [], [], [], [], [], []
    purposes = d["fn"]
    seen = set()
    for i, l in enumerate(lines, 1):
        m = re.match(r"^(static )?func (\w+)\(", l)
        if m:
            name = m.group(2)
            seen.add(name)
            e = {"name": name, "line": i, "static": bool(m.group(1)), "what": purposes.get(name, "(未標註)")}
            if name.startswith("_"):
                e["private"] = True
            if name in ("_ready", "_process", "_input", "_unhandled_input", "_draw", "_notification", "_init", "_exit_tree", "_get_drag_data", "_gui_input", "_can_drop_data", "_drop_data"):
                e["godot_callback"] = True
            funcs.append(e)
        m = re.match(r"^signal (.+)", l)
        if m:
            sigs.append("L%d: %s" % (i, m.group(1).strip()))
        if ".connect(" in l:
            conns.append("L%d: %s" % (i, l.strip()[:150]))
        m = re.match(r"^(const|static var) (\w+)", l)
        if m:
            end = span_end(lines, i - 1)
            rng = "L%d" % i if end == i else "L%d-%d" % (i, end)
            consts.append("%s %s (%s)" % (m.group(1), m.group(2), rng) + ((" = " + l.split("=", 1)[1].strip()[:70]) if end == i and "=" in l and "preload" not in l else ""))
        if "preload(" in l or re.search(r"\bload\(", l):
            deps.append("L%d: %s" % (i, l.strip()[:130]))
        if NODE_RE.search(l) or any(c not in SKIP_NEW for c in NEW_RE.findall(l)):
            nodes.append("L%d: %s" % (i, l.strip()[:110]))
    missing = [k for k in purposes if k not in seen]
    if missing:
        print("UNUSED purposes", f, missing, file=sys.stderr)
    rows.append({
        "path": f, "lines": nl, "bytes": len(raw), "class_name": "(無)", "extends": ext[0].split(None, 1)[1] if ext else "",
        "role": d["role"], "functions": funcs, "signals": sigs, "connects": conns, "constants": consts,
        "depends_on": {"preload_load": deps, "core_or_classic_calls": d.get("core", [])},
        "used_by": d["used"], "core_state_access": d["state"], "nodes": nodes, "sections": d["sec"], "notes": d["notes"],
    })
out = {"contract": "wf-table/1", "source": "README.md", "extracted": "2026-12-08",
       "columns": ["path", "lines", "bytes", "class_name", "extends", "role", "functions", "signals", "connects", "constants", "depends_on", "used_by", "core_state_access", "nodes", "sections", "notes"],
       "rows": rows}
open(OUT, "w", encoding="utf-8", newline="\n").write(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
print(len(rows), "rows")
