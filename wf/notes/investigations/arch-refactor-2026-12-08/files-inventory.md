# 追蹤檔總表與清單（題 1）

資料：[files.json](files.json)（869 列，欄 path／bytes／lines／kind／area）、[files-inventory.json](files-inventory.json)（各門檻清單，欄 list／path／bytes／lines／kind）、[folders.json](folders.json)（180 個目錄，各層）。產生腳本 `raw/t15-files.py`，以 `python -B` 執行，單一 `git cat-file --batch` 程序讀 HEAD blob。

## 量法與驗證

- bytes＝HEAD blob 位元組；lines＝blob 內 `\n` 數（等同 `wc -l`）；blob 含 NUL 視為二進位，lines 為空字串（9 檔）。已抽查 3 檔與 `git show HEAD:<檔>` 的 bytes、行數相同。
- 驗證指令與輸出：`git ls-files -z | tr '\0' '\n' | wc -l` 輸出 `869`；`files.json` rows＝869、path 去重後 869、bytes 總和 14,203,904。
- 非 ASCII 路徑：`wf/org/qa/assets/v3-first-slice-2026-11-25/final-shots/test-results/` 下 6 個 png 資料夾名含中文，腳本以 `-z` 取路徑故無引號問題。

## kind 分類規則（依序判）

1. 副檔名 png／pdf／ttf 等 → binary（9 檔）。
2. 路徑在 `wf/`：.md→wf-doc；.json／.csv→data；.py／.ps1／.ts／.mjs／.js→tool；其餘（.log、.patch、.txt、_entry、.gdignore）→other。
3. .tscn→scene；.tres／.import／.uid→resource。
4. `tests/simulation`、`tests/e2e`：.md→doc，其餘→legacy-ts；其他 `tests/` 檔：.md→doc，其餘→test（含 `tests/parity/fixtures.json`、`tests/GodotCore/*.json`）。
5. config：project.godot、export_presets.cfg、.gitignore、.gitattributes、package.json、package-lock.json、tsconfig.json、`.github/`、`.codex/` 下檔。
6. legacy-ts：vite.config.ts、playwright.config.ts、index.html，以及 `src/` 下 .ts／.js／.mjs／.css／.html。
7. `tools/`：.md→doc，其餘→tool。`.agents/`：.py／.ps1→tool；.gd→gdscript；.yaml／.json／.toml→config；.md／.txt→doc；其餘→other。`addons/`：.gd→gdscript；.json／.csv→data；.md→doc；.cfg→config；其餘→other。
8. `src/`：.gd→gdscript；.json→data；.md／.txt→doc。其餘：.md／.txt→doc；.json／.csv→data；根目錄 .ts／.js／.mjs→legacy-ts；餘者 other。
- `area` 欄：addons→`third-party:addons/godot_mcp`；.agents→`agent-skill:.agents`；`wf/` 依第二層（org／aos／tools／archive／notes／workflows）；src、tests 依第二層；根目錄檔→root。
- 注意：`.agents/` 的 .md 計為 doc、`addons/` 的 .md 計為 doc；kind 不含 wf-doc。`wf/` 下 .ts／.py（wf/org 資產腳本）計 tool；`wf/org/dev/assets/**/native-sources` 的 .ts 副本同樣計 tool。

## kind 彙總（檔數／bytes）

gdscript 91／1,145,025；scene 2／803；resource 128／5,212；test 40／1,290,740；legacy-ts 120／564,781；doc 56／283,332；wf-doc 111／514,096；data 180／7,378,132；tool 66／377,915；config 12／58,841；binary 9／2,128,884；other 54／456,143。

## 清單（詳見 files-inventory.json）

- > 1,000,000 bytes：0 檔。500,001–1,000,000：3 檔 — `wf/org/dev/assets/pd10-redraw-v1-2026-11-25/comparison-summary.json` 922,680；`tests/parity/fixtures.json` 905,485；`wf/org/dev/assets/v3-sandbox-2026-11-25/follow-up/spells300-results.json` 643,082。
- > 300 行的程式檔（.gd／.ts／.js／.mjs／.py／.ps1）：24 檔。其中非第三方：`src/Classic/battle_engine.gd` 371、`src/Core/arena_items.gd` 430、`src/Godot/Input/settings_panel.gd` 308、`src/Godot/arena_view.gd` 328、`tests/GodotCore/classic.gd` 349、`tests/GodotCore/equipment.gd` 656、`tests/GodotUI/integration_controls.gd` 320、`layout_cases.gd` 304、`pregame_cases.gd` 338；其餘 15 檔為 `addons/godot_mcp` 14 檔與 `.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py`（1,273 行）。.ts／.js／.mjs 無超過 300 行者。
- > 8192 bytes 的 .md：24 檔（`wf/` 內 15、`.agents` 5、`addons` 2、`docs/combat-prototype.md` 22,496、`PROJECT.md` 12,497）。最大為 `wf/notes/investigations/multi-agent-roles.md` 16,703 與 `addons/godot_mcp/README.md` 16,465。全列見 json。
- repo 根目錄檔：14 個（.gitattributes、.gitignore、AGENTS.md、CLAUDE.md、PROJECT.md、README.md、export_presets.cfg、index.html、package-lock.json 49,128、package.json、playwright.config.ts、project.godot、tsconfig.json、vite.config.ts），共 71,380 bytes。
- 目錄統計：`folders.json` 欄 direct／total（直接／含子層檔數）、direct_small／total_small（< 1024 bytes 的檔數）、direct_bytes／total_bytes。全庫 < 1 KB 小檔 287 檔。第一層 total_small：wf 111、src 66、addons 53、tests 39、docs 3。直接小檔最多的目錄：`addons/godot_mcp/native_mcp` 25、`tests/GodotCore` 24、`src/Godot` 12、`src/Core` 12、`tests/GodotUI` 10（多為 .gd.uid）。檔數最多的單一目錄：`tests/GodotCore` 51、`addons/godot_mcp/native_mcp` 46、`tests/simulation` 34、`src/Core` 25。
