"""S4 tables: file moves, path edits, done checks. Run from repo root against the HEAD tree."""
import glob, json, re
OUT = "wf/org/design/assets/plans/godot-architecture-v2/"
SRC_TOUCHED = {"src/Godot/arena_view.gd": "S1 改 :11、S2 改 :5",
               "src/Godot/Classic/classic_view.gd": "S3 改 :5", "src/Godot/Classic/classic_board.gd": "S3 改 :5",
               "src/Godot/Classic/classic_display.gd": "S3 改 :3",
               "tests/GodotUI/field_controls_cases.gd": "S2 改 :3", "tests/GodotUI/hand_pages_cases.gd": "S2 改 :4"}

def dump(name, source, columns, rows):
    json.dump({"contract": "wf-table/1", "source": source, "extracted": "2026-12-08", "columns": columns, "rows": rows},
              open(OUT + name, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)

def target(old):
    rel = old[len("src/Godot/"):]
    name = rel.split("/")[-1]
    if "/" in rel:
        folder = rel.split("/")[0].lower()
        return ("src/ui/classic/" if folder == "classic" else
                "src/ui/input/" if folder == "input" else "src/ui/arena/" + folder + "/") + name
    if name == "main.gd":
        return "src/ui/main.gd"
    if name == "widgets.gd":
        return "src/ui/shared/widgets.gd"
    if name in ("arena_hand.gd", "hand_cards.gd", "hand_resources.gd", "card_button.gd"):
        return "src/ui/arena/hand/" + name
    return "src/ui/arena/" + name

files = sorted(p.replace("\\", "/") for p in glob.glob("src/Godot/**/*.gd", recursive=True))
MOVES = {p: target(p) for p in files}
lines = {p: sum(1 for _ in open(p, encoding="utf-8")) for p in files}
dump("s4-moves.json", "src/Godot @ HEAD；佈局檔的 src/ui 目錄樹", ["id", "old", "new", "lines", "note"],
     [{"id": "M%02d" % (i + 1), "old": p, "new": MOVES[p], "lines": str(lines[p]),
       "note": "連同 .gd.uid 一起搬，uid 內容不變"} for i, p in enumerate(files)])

def rewrite(text):
    return re.sub(r"res://(src/Godot/[A-Za-z_/]+\.gd)", lambda m: "res://" + MOVES[m.group(1)], text)

rows = []
scan = files + sorted(glob.glob("tests/**/*.gd", recursive=True)) + ["scenes/main.tscn"]
for p in scan:
    p = p.replace("\\", "/")
    for n, line in enumerate(open(p, encoding="utf-8"), 1):
        if "res://src/Godot/" in line:
            rows.append({"phase": "S4a", "file": p, "line": str(n), "before": line.strip(),
                         "after": rewrite(line).strip(), "recheck": SRC_TOUCHED.get(p, "")})
rows += [
 {"phase": "S4a", "file": "export_presets.cfg", "line": "8", "before": "include_filter 中的 src/Godot/*.gd,src/Godot/*.gd.uid",
  "after": "src/ui/*.gd,src/ui/*.gd.uid（* 會比對子資料夾，與現在的寫法同義）", "recheck": "S1、S2、S3 都改同一行"},
 {"phase": "S4a", "file": "export_presets.cfg", "line": "23", "before": "同上", "after": "同上", "recheck": "S1、S2、S3 都改同一行"},
 {"phase": "S4a", "file": "tools/subset-ui-font.py", "line": "18", "before": "資料夾清單中的 \"src/Godot\"",
  "after": "\"src/ui\"", "recheck": "S2、S3 已改同一行"},
]
for i, r in enumerate(rows):
    r["id"] = "P%02d" % (i + 1)
cols = ["id", "phase", "file", "line", "before", "after", "recheck"]
import gen_s4b
rows += gen_s4b.EDITS
for i, r in enumerate(rows):
    r["id"] = "E%02d" % (i + 1)
dump("s4-edits.json", "S4a：grep res://src/Godot @ HEAD，改後字串以 S3 完成後為準；S4b：細化線設計", cols, [{k: r.get(k, "") for k in cols} for r in rows])
gen_s4b.write(dump, MOVES)
print(len(files), len(rows))
