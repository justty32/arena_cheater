import json, os
OUT = r"C:\code\mine\arena_cheater\wf\notes\investigations\arch-refactor-2026-12-08"
F = json.load(open(os.path.join(OUT, "files.json"), encoding="utf-8"))["rows"]
def stat(prefix=None, exact=None, direct=False):
    if exact: s = [r for r in F if r["path"] == exact]
    else:
        s = [r for r in F if r["path"].startswith(prefix + "/") and (not direct or "/" not in r["path"][len(prefix)+1:])]
    return len(s), sum(int(r["bytes"]) for r in s)
MT = "tests/GodotCore/metadata.gd"
rows = []
def row(path, scope, purpose, status, godot_refs, other_refs, note="", **kw):
    n, b = stat(**kw) if kw else stat(exact=path)
    rows.append({"path": path, "scope": scope, "files": str(n), "bytes": str(b), "purpose": purpose, "status": status,
                 "godot_evidence": godot_refs, "legacy_or_ci_evidence": other_refs, "note": note})
row("src/arena/data/arena-balance.json","file","圓場數值現值（wf-table/1）；Godot 執行期、測試、字型工具讀取","godot-runtime",
    "src/Core/arena_shared.gd:4; src/Godot/arena_view.gd:11,55; tests/GodotCore/data.gd:4; tests/GodotCore/metadata.gd:4; tests/GodotUI/font.gd:4; export_presets.cfg:8,23 (include_filter); tools/subset-ui-font.py:21",
    "tools/parity-oracle.mjs:82 (sha256); 舊 TS src/arena/shared/balance.ts import (balance.ts 對該 json 的 import)","同時被匯出（PCK）涵蓋")
row("src/arena/data/arena-balance-meta.json","file","同 id 的來源／決策 metadata；僅測試驗證","godot-test",
    "tests/GodotCore/metadata.gd:5","tests/simulation/arena-balance-metadata.test.ts（舊 Vitest，未驗證其 import 行）","export_presets.cfg include_filter 未含；src/arena/README.md 稱僅測試驗證",exact=None) if False else None
row("src/arena/data/arena-balance-meta.json","file","同 id 的來源／決策 metadata；僅測試驗證","godot-test",
    "tests/GodotCore/metadata.gd:5","舊 Vitest tests/simulation/arena-balance-metadata.test.ts（缺：未逐行驗證其 import）","export_presets.cfg:8,23 include_filter 未列入，不進 PCK")
row("src/arena/shared/balance-schema.ts","file","id／型別／單位契約（TS）；Godot 測試以 regex 讀它並與 Catalog.SCHEMA 比對","godot-test",
    "tests/GodotCore/metadata.gd:6,50-56 (TS_SCHEMA_PATH 讀取)","舊 TS 工具鏈 import","唯一被 Godot 測試『解析內容』的 TS 檔")
row("src/arena/shared/balance.ts","file","typed 數值載入（TS）；Godot 測試斷言其存在於掃描清單","godot-test",
    "tests/GodotCore/metadata.gd:38 (斷言 in files); :36-45 掃描讀取","舊 TS 工具鏈；tools/parity-oracle.mjs 經 engine.ts 傳遞載入","")
row("src/arena/sim","folder","舊 TS 圓場模擬核心（engine／combat／damage／arrows／geometry）","godot-test-scan-and-meta-source",
    "tests/GodotCore/metadata.gd:36-45 掃描讀取所有 .ts；engine.ts、engine-combat.ts、engine-damage.ts、engine-arrows.ts 為 arena-balance-meta.json source_path 值，經 metadata.gd:167-172 驗存在",
    "tools/parity-oracle.mjs:19 載入 arena/sim/engine.ts；舊 Vitest tests/simulation","",prefix="src/arena/sim")
row("src/arena/items","folder","舊 TS 卡牌與道具（engine-cards／items／traps／equipment）","godot-test-scan-and-meta-source",
    "metadata.gd:36-45 掃描；engine-cards/items/traps.ts、equipment.ts 為 meta source_path 值（metadata.gd:167-172）",
    "parity-oracle 傳遞載入（sim/engine.ts import）；舊 Vitest","",prefix="src/arena/items")
row("src/arena/shared (除 balance.ts、balance-schema.ts)","folder","舊 TS 共用型別、規則、卡牌表、資源、目標、狀態、格式","godot-test-scan-and-meta-source",
    "metadata.gd:36-45 掃描；card-catalog.ts、rules.ts 為 meta source_path 值","tools/parity-oracle.mjs:21 載入 card-catalog.ts；其餘經傳遞載入","bytes／files 含 balance.ts 與 balance-schema.ts（見上兩列，重複計）",prefix="src/arena/shared")
row("src/arena/scene","folder","舊 TS 場景演出（animation／puppet／projection／view 等）","godot-test-scan-only",
    "metadata.gd:36-45 掃描（只檢查無 authoring marker 與非空）","舊 Vite 介面 import；無 Godot 讀取其內容","parity-oracle 不載入（可達集 24 檔不含此資料夾）",prefix="src/arena/scene")
row("src/arena/ui","folder","舊 TS／CSS 圓場介面（app、hud、input、hand…）","godot-test-scan-only",
    "metadata.gd:36-45 掃描 .ts／.css（extension 集合含 ts、css、html，metadata.gd:~182）","舊 Vite 介面；src/main.ts import","",prefix="src/arena/ui")
row("src/arena (頂層 app/engine/model/projection.ts + README.md)","folder","相容 re-export 入口與舊導航 README","godot-test-scan-only",
    "metadata.gd:36-45 掃描 .ts","src/arena/README.md 為舊導航；wf/workflows/common/code-map.md 以 src/arena/README.md 連結","",prefix="src/arena",direct=True)
row("src/game","folder","舊 TS 經典棋盤模擬（attacks／combat／engine／model／pathfinding／rules）","godot-test-scan-only",
    "metadata.gd:36-45 掃描；src/Classic/README.md:23,33-37 文字引用 model.ts、engine.ts 等（文件）","tools/parity-oracle.mjs:20 載入 game/engine.ts；舊 Vitest tests/simulation/battle.test.ts 等","",prefix="src/game")
row("src/ui","folder","舊 Vite 介面：棋盤、特效、樣式（.ts／.css）","godot-test-scan-only",
    "metadata.gd:36-45 掃描 .ts／.css","舊 Vite 介面；parity-oracle 不載入","",prefix="src/ui")
row("src/main.ts","file","舊 Vite 入口（index.html 的 script src）","godot-test-scan-only",
    "metadata.gd:36-45 掃描","index.html:12 以 /src/main.ts 載入；wf/aos/tools/arena_verify/tool.py:68 列為錨點檔","")
row("src/classic.ts","file","舊經典原型入口（?prototype=classic）","godot-test-scan-only",
    "metadata.gd:36-45 掃描","src/main.ts:4-5 動態 import(./classic)；import ./game/engine、./ui/board 等（src/classic.ts:1-5）","")
row("index.html","file","舊 Vite HTML 入口","legacy-toolchain-only",
    "無（git grep 範圍 src/tests/tools/scenes/project.godot/export_presets.cfg/.github 無引用）","vite 約定入口；.github/workflows/pages.yml:87 的 index.html 是 Godot Web 匯出產物名，與此檔無關","")
row("package.json","file","npm scripts 與 devDependencies","legacy-toolchain-only",
    "無","scripts：dev=vite --host 0.0.0.0；build=tsc --noEmit && vite build；preview=vite preview --host 0.0.0.0；test=vitest run；test:e2e=playwright test（package.json:8-12）。devDependencies：@playwright/test 1.64.1、typescript 7.0.2、vite 8.3.5、vitest 5.0.5；engines node>=22.12.0。wf/aos/tools/arena_verify/tool.py:103 以 npm test／npm run build 呼叫；arena_e2e/runner.py:192 呼叫 npm run test:e2e","pages.yml 無 npm／node 步驟（grep npm|node|vite|tsc|vitest|playwright|setup-node 於該檔無命中）")
row("package-lock.json","file","npm 鎖檔（lockfileVersion 3，84 個套件條目）","legacy-toolchain-only",
    "無","npm 安裝用；arena_verify/tool.py:68 列為錨點檔","")
row("vite.config.ts","file","Vite／Vitest 設定（base './'；vitest include tests/**/*.test.ts）","legacy-toolchain-only","無","vite、vitest；arena_verify/tool.py:68 錨點檔","")
row("tsconfig.json","file","TypeScript 設定（include src、tests、兩個 config）","legacy-toolchain-only","無","npm run build 的 tsc --noEmit；arena_verify/tool.py:68 錨點檔","")
row("playwright.config.ts","file","Playwright 設定（testDir ./tests/e2e；webServer npm run dev）","legacy-toolchain-only","無","playwright；wf/aos/tools/arena_e2e/runner.py:176-178 產生覆寫設定","")
row("tests/e2e","folder","舊 Playwright 案例與輔助（12 .ts 加 README）","legacy-toolchain-only",
    "無 Godot 讀取","playwright.config.ts testDir；wf/aos/tools/arena_e2e/runner.py:178；tests/README.md 與 wf/workflows/testing.md 以連結描述","",prefix="tests/e2e")
row("tests/simulation","folder","舊 Vitest 案例與輔助（.test.ts 與 values／helpers 輔助 .ts，加 README）","legacy-toolchain-only",
    "無 Godot 讀取其內容；tests/GodotCore/coverage.json 的 old_path 欄文字引用其檔名（coverage.md:3 稱收錄 181 個宣告），無 .gd 讀取 coverage.json（git grep 無 .gd 命中）",
    "vite.config.ts vitest include；arena_verify/tool.py:78 以 src/arena＋tests/simulation 判定專案版面","",prefix="tests/simulation")
row("tests/parity/fixtures.json","file","舊 TS 引擎產生的 26 個整局重播 reference 案例","godot-test",
    "tests/GodotCore/parity.gd:3,17 (FIXTURE、load_fixture)；tests/GodotCore/run.gd:5 preload parity.gd","由 tools/parity-oracle.mjs:85 寫出（writeFileSync tests/parity/fixtures.json）","905485 bytes，為追蹤檔最大者；不進 PCK（export_presets exclude tests/*）")
row("tools/parity-oracle.mjs","file","離線 reference 產生器；Node 內建 TS erasure、無 npm","legacy-toolchain-only",
    "無 Godot 讀取","讀：src/arena/sim/engine.ts、src/game/engine.ts、src/arena/shared/card-catalog.ts（:19-21，並傳遞載入 24 個 .ts）、src/arena/data/arena-balance.json（:82）；source 優先 legacy/web/src（HEAD 無此目錄，:10）。寫：tests/parity/fixtures.json（:85）。tools/godot-mcp.ps1:120 只列 node_modules 等目錄名","須 Node 執行（本次未執行）")
row(".github/workflows/pages.yml","file","GitHub Pages CI：Godot 匯入、10 個 headless runner、Web 匯出","godot-ci-only",
    "pages.yml:65-74 執行 Godot runner；:82 匯出 Web；:87 驗證 index.html／index.js／index.wasm／index.pck","不含 npm／node／vite／tsc／vitest／playwright 步驟（grep 無命中）","parity 由 tests/GodotCore/run.gd 內部跑")
row("export_presets.cfg","file","Godot 匯出（Windows、Web）","godot-runtime",
    "export_presets.cfg:8,23 include_filter 納入 src/arena/data/arena-balance.json；:9,24 exclude_filter 含 wf/*、tests/*、node_modules/*、dist/*","無","TS 檔、arena-balance-meta.json、tests/parity 未納入 PCK")
row("wf 下與 tools 外的其他 .ts（wf/org 資產腳本與 native-sources 副本）","folder","舊 TS 審計與沙盒腳本、src/arena 副本快照","no-reference",
    "無（git grep 於 src/tests/tools/scenes/project.godot/export_presets.cfg/.github 無命中）","歸屬 wf/org 研究資產","27 個 .ts（另 tools/parity-oracle.mjs 為第 28 個 .ts／.js／.mjs 非 src/tests 檔）",prefix="wf/org/dev/assets") if False else None
x=[r for r in F if r["path"].startswith("wf/") and r["path"].endswith((".ts",".js",".mjs"))]
rows.append({"path":"wf/ 下所有 .ts（wf/org/dev/assets 的審計、沙盒腳本與 native-sources 副本）","scope":"folder","files":str(len(x)),"bytes":str(sum(int(r["bytes"]) for r in x)),
 "purpose":"歷史研究資產（舊 TS 腳本與 src/arena 副本快照）","status":"no-reference-from-godot",
 "godot_evidence":"無（git grep 於 src/、tests/、tools/、scenes/、project.godot、export_presets.cfg、.github/ 未涉及 wf/org/dev/assets）","legacy_or_ci_evidence":"缺：未逐檔查 wf 內部相互引用","note":"export_presets.cfg:9,24 exclude wf/*"})
json.dump({"contract":"wf-table/1","source":"legacy.md","extracted":"2026-12-08","columns":["path","scope","files","bytes","purpose","status","godot_evidence","legacy_or_ci_evidence","note"],"rows":rows},open(os.path.join(OUT,"legacy.json"),"w",encoding="utf-8",newline="\n"),ensure_ascii=False,indent=0)
print(len(rows))
