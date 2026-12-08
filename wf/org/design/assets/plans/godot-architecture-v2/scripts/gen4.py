"""Done-check and edit-position tables for the codex task books. Run from repo root."""
import json
OUT = "wf/org/design/assets/plans/godot-architecture-v2/"

def dump(name, source, columns, rows):
    json.dump({"contract": "wf-table/1", "source": source, "extracted": "2026-12-08", "columns": columns, "rows": rows},
              open(OUT + name, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)

FACADE = ("py -B -c \"import json,re;s=open('src/sim/arena/engine.gd',encoding='utf-8').read();"
          "r=json.load(open('wf/org/design/assets/plans/godot-architecture-v2/facade.json',encoding='utf-8'))['rows'];"
          "print([x['member'] for x in r if x['section']!='經典公開 API' and not re.search(r'^(static )?(func|const|var) '+re.escape(x['member'])+r'\\b',s,re.M)])\"")
CJK = ("py -B -c \"import subprocess,glob,re;o=''.join(subprocess.run(['git','show','HEAD:'+p],capture_output=True).stdout.decode() "
       "for p in subprocess.run(['git','ls-files','src/Core/*.gd'],capture_output=True,text=True).stdout.split());"
       "n=''.join(open(p,encoding='utf-8').read() for p in glob.glob('src/sim/**/*.gd',recursive=True));"
       "c=lambda t:set(re.findall('[\\u4e00-\\u9fff]',t));print(c(n)-c(o))\"")
S2_FILES = ("ls src/sim/common/sim_base.gd src/sim/arena/{engine,config,catalog,setup}.gd src/sim/arena/README.md "
            "src/sim/arena/rules/{feedback,geometry,stones,status,equipment,outcome,damage,combat,deck,traps,throws,card_play}.gd "
            "src/sim/arena/opponents/{roster,turn,policy,tactics,candidates,resources}.gd 2>&1 | grep -c 'No such'")
D = [
 ("S2", "test -e src/Core && echo LEFT", "無輸出", "src/Core 已刪"),
 ("S2", S2_FILES, "0", "23 個新檔都在"),
 ("S2", "grep -rn '^extends \"res://src' src/sim", "0 行", "沒有 extends 鏈"),
 ("S2", "grep -rn 'engine' src/sim/arena/opponents", "0 行", "AI 不再拿 engine"),
 ("S2", "grep -rnE '^func |^var ' src/sim/arena/rules src/sim/arena/opponents src/sim/common src/sim/arena/setup.gd src/sim/arena/catalog.gd", "0 行", "規則模組全是 static、無狀態"),
 ("S2", "grep -rn 'call(\"' src/sim", "0 行", "沒有字串呼叫"),
 ("S2", "grep -rn 'src/Core' src tests tools export_presets.cfg .github", "0 行", "沒有舊路徑"),
 ("S2", "wc -l src/sim/*/*.gd src/sim/*/*/*.gd", "total 以外每行 ≤ 300", "單檔行數"),
 ("S2", FACADE, "[]", "門面成員一個不缺"),
 ("S2", "grep -rnE 'rationale|source_locator|source_revision|arena-balance-meta' src/sim", "0 行", "metadata.gd 的禁用字"),
 ("S2", CJK, "set()", "沒有新增舊碼沒有的中文字（font.gd）"),
 ("S3", "test -e src/Classic && echo LEFT", "無輸出", "src/Classic 已刪"),
 ("S3", "ls src/sim/classic/{engine,units,brain,combat,grid}.gd src/sim/classic/README.md 2>&1 | grep -c 'No such'", "0", "6 個新檔都在"),
 ("S3", "grep -rnE '^func |^var ' src/sim/classic/units.gd src/sim/classic/brain.gd src/sim/classic/combat.gd src/sim/classic/grid.gd", "0 行", "四檔全是 static"),
 ("S3", "grep -rn '1664525\\|1.0 / 30.0' src/sim/classic", "0 行", "LCG 與步長改用 sim_base"),
 ("S3", "grep -rn 'src/Classic' src tests tools export_presets.cfg .github", "0 行", "沒有舊路徑"),
 ("S3", "grep -cE '^(const|func) (create_battle|toggle_battle|advance_battle|use_cheat|BATTLE_SPEEDS|BOARD_SIZE|CHEAT_COST|CHEAT_HEAL|CHEAT_STAMINA|ROLE_NAMES|TEAM_NAMES)\\b' src/sim/classic/engine.gd", "11", "經典門面 11 個成員"),
 ("S3", "wc -l src/sim/classic/*.gd", "total 以外每行 ≤ 300", "單檔行數"),
 ("S3", "grep -rnE 'rationale|source_locator|source_revision|arena-balance-meta|call\\(\"' src/sim/classic", "0 行", "禁用字與字串呼叫"),
]
dump("done-checks.json", "task-s2.md", ["id", "phase", "command", "expect", "meaning"],
     [{"id": "%s-%02d" % (p, sum(1 for x in D[:i + 1] if x[0] == p)), "phase": p, "command": c, "expect": e, "meaning": m}
      for i, (p, c, e, m) in enumerate(D)])

ARENA = "preload 路徑改成 res://src/sim/arena/engine.gd"
POL = "Policy.* 呼叫的第一個引数 engine 改成 engine.ctx".replace("引数", "引數")
EXP2 = ("include_filter 中的 src/Core/*.gd,src/Core/*.gd.uid 換成 src/sim/common/*.gd,src/sim/common/*.gd.uid,"
        "src/sim/arena/*.gd,src/sim/arena/*.gd.uid,src/sim/arena/rules/*.gd,src/sim/arena/rules/*.gd.uid,"
        "src/sim/arena/opponents/*.gd,src/sim/arena/opponents/*.gd.uid")
CL = "preload 路徑改成 res://src/sim/classic/engine.gd"
EXP3 = "include_filter 中的 src/Classic/*.gd,src/Classic/*.gd.uid 換成 src/sim/classic/*.gd,src/sim/classic/*.gd.uid"
E = [
 ("S2", "src/Godot/arena_view.gd", "5", ARENA),
 ("S2", "tests/GodotCore/run.gd", "3", ARENA),
 ("S2", "tests/GodotCore/opponent_cases.gd", "3", ARENA),
 ("S2", "tests/GodotCore/opponent_evaluation.gd", "4", ARENA + "（不在 CI，同批改）"),
 ("S2", "tests/GodotCore/opponent_strategy_cases.gd", "3", ARENA),
 ("S2", "tests/GodotUI/field_controls_cases.gd", "3", ARENA),
 ("S2", "tests/GodotUI/hand_pages_cases.gd", "4", ARENA),
 ("S2", "tests/GodotCore/metadata.gd", "3", "Catalog 的 preload 改成 res://src/sim/arena/catalog.gd"),
 ("S2", "tests/GodotCore/metadata.gd", "38", "字串 res://src/Core/arena_shared.gd 改成 res://src/sim/arena/config.gd"),
 ("S2", "tests/GodotCore/opponent_cases.gd", "261", POL),
 ("S2", "tests/GodotCore/opponent_cases.gd", "264", POL),
 ("S2", "tests/GodotCore/opponent_strategy_replay.gd", "45", POL),
 ("S2", "export_presets.cfg", "8", EXP2),
 ("S2", "export_presets.cfg", "23", EXP2),
 ("S2", "tools/subset-ui-font.py", "18", "資料夾清單的 \"src/Core\" 改成 \"src/sim\""),
 ("S2", "src/Core/README.md", "全檔", "改寫後放到 src/sim/arena/README.md：API 範例的 preload 改新路徑，對手檔案導航改指 opponents/ 新檔，其餘文字不動"),
 ("S3", "src/Godot/Classic/classic_board.gd", "5", CL),
 ("S3", "src/Godot/Classic/classic_display.gd", "3", CL),
 ("S3", "src/Godot/Classic/classic_view.gd", "5", CL),
 ("S3", "tests/GodotCore/run.gd", "4", CL),
 ("S3", "export_presets.cfg", "8", EXP3),
 ("S3", "export_presets.cfg", "23", EXP3),
 ("S3", "tools/subset-ui-font.py", "18", "資料夾清單刪去 \"src/Classic\"（S2 已有 \"src/sim\"）"),
 ("S3", "src/Classic/README.md", "全檔", "改寫後放到 src/sim/classic/README.md：preload 範例改新路徑；TypeScript 對照段與 :23 的連結（S1 後已指 ../../legacy/web/src/game/*.ts）因多一層目錄改成 ../../../legacy/web/src/game/*.ts，並註明各函式現在所在的檔"),
]
dump("edits.json", "task-s2.md", ["id", "phase", "file", "line", "change"],
     [{"id": "%s-%02d" % (p, sum(1 for x in E[:i + 1] if x[0] == p)), "phase": p, "file": f, "line": l, "change": c}
      for i, (p, f, l, c) in enumerate(E)])
print(len(D), len(E))
