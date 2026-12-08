# 架構重設與拆檔前的事實底稿（2026-12-08）

資料蒐集線產物：只收事實與出處，不含設計與建議。後續彙總、設計、細化都從這裡取材，不必重讀整個 repo。
資料檔一律是 `wf-table/1`，查法見工作流的資料檔說明。行號以 HEAD `3b5aac8` 為準。

## 產出檔

<!-- wf-nav -->
| 題 | 檔 | 內容 |
|----|----|------|
| 1 | [files-inventory.md](files-inventory.md) | 量法、kind 分類規則、列數驗證、各門檻清單摘要 |
| 1 | [files.json](files.json) | 869 個追蹤檔的 path／bytes／lines／kind／area |
| 1 | [files-inventory.json](files-inventory.json) | >500 KB 檔、>300 行程式檔、>8192 bytes md、根目錄檔 |
| 1 | [folders.json](folders.json) | 180 個目錄的檔數、<1 KB 小檔數、bytes |
| 2 | [gd-cards-core.md](gd-cards-core.md) | src/Core＋src/Classic 13 檔的模式事實（繼承鏈、狀態鍵、重複、大檔區段）|
| 2 | [gd-cards-core.json](gd-cards-core.json) | 13 檔逐檔卡：函式、常數、依賴、被誰用、狀態鍵、職責區段 |
| 2 | [gd-cards-ui.md](gd-cards-ui.md) | src/Godot 34 檔的模式事實（寫核心狀態處、節點樹、跨檔私有存取）|
| 2 | [gd-cards-ui.json](gd-cards-ui.json) | 34 檔逐檔卡：另含 signal、connect、節點、核心狀態存取 |
| 3 | [deps-dataflow.md](deps-dataflow.md) | 依賴總覽、循環／雙向檢查（入口，連到下列 4 份）|
| 3 | [deps-dataflow-arena.md](deps-dataflow-arena.md) | 圓場開局→步進→清算→結算呼叫鏈 |
| 3 | [deps-dataflow-classic.md](deps-dataflow-classic.md) | 經典呼叫鏈、介面每幀如何驅動兩套核心 |
| 3 | [deps-dataflow-boundary.md](deps-dataflow-boundary.md) | 核心／介面邊界穿透處、arena 與 classic 重複 |
| 3 | [deps-dataflow-scene.md](deps-dataflow-scene.md) | main.tscn、project.godot、.uid／.import／.tres |
| 3 | [deps-edges.json](deps-edges.json) | 109 條依賴邊（靜態 81、動態 28）|
| 3 | [state-shape.json](state-shape.json) | 圓場 28／經典 16 個頂層狀態鍵與 writers／readers |
| 3 | [signals.json](signals.json) | 116 筆 signal 宣告、emit、connect |
| 4 | [tests-tools.md](tests-tools.md) | 測試目錄、runner、案例數、parity fixtures |
| 4 | [tests-tools-ci-export.md](tests-tools-ci-export.md) | tools/ 各檔、pages.yml 步驟、export_presets 重點 |
| 4 | [tests-inventory.json](tests-inventory.json) | 每個 runner／suite 一列 |
| 4 | [tests-fragile.json](tests-fragile.json) | 113 處重構會斷的路徑、節點名、私有成員、常數 |
| 5 | [legacy.md](legacy.md) | 舊 TS／Vite 殘留哪些仍被 Godot 讀、哪些只剩對照 |
| 5 | [legacy.json](legacy.json) | 27 列，用途、bytes、引用證據 |
| 6 | [docs-inventory.md](docs-inventory.md) | 文件盤點入口：擠／肥／小檔、大清單、錨點（連到下列 4 份）|
| 6 | [docs-inventory-legacy.md](docs-inventory-legacy.md) | 以 npm／Node／aos／`/tmp/aos` 為前提的文件 |
| 6 | [docs-inventory-specs.md](docs-inventory-specs.md) | 兩週未動檔、spec／plan 封存狀態 |
| 6 | [docs-inventory-top.md](docs-inventory-top.md) | 根目錄與 docs/ 結構、誰可寫 |
| 6 | [docs-inventory-codemap.md](docs-inventory-codemap.md) | code-map 與實際檔案對照 |
| 6 | [legacy-docs.json](legacy-docs.json)、[docs-stale.json](docs-stale.json)、[docs-specs-plans.json](docs-specs-plans.json)、[docs-biglists.json](docs-biglists.json)、[docs-headings.json](docs-headings.json)、[docs-codemap-gap.json](docs-codemap-gap.json) | 題 6 各小題資料 |
| 7 | [constraints.md](constraints.md) | 規矩約束的分類統計、易踩條文、矛盾與過時條文 |
| 7 | [constraints.json](constraints.json) | 61 條約束，含原文短引、出處、hard／soft、與現狀衝突 |

`raw/`：各子 agent 的產生腳本、工具原文輸出（`t6-*.txt` 等）與共同任務書，留作出處，不屬正式產出。

## 問題

在不改原意的前提下重構拆檔、tidy 並重新設計架構之前，現役 Godot 專案、舊原型殘留、測試、文件與規矩的實際狀況是什麼？

## 方法

帶隊 opus 切 7 題，派 6 個 sonnet 子 agent（同時至多 3 個）：題 2 分核心／介面兩批，題 3＋4 一個，題 1＋5 一個，題 6、題 7 各一個。只用唯讀 git、檔案讀取與 `wf/tools/` 的 Python 唯讀工具（`py -B`）；未執行 Godot、Node、npm。帶隊每題開檔抽查至少 3 筆行號，抽查不過退回原子 agent 修。

## 發現摘要

- 追蹤檔 869 個，無檔 >1,000,000 bytes；最接近者 `wf/org/dev/assets/pd10-redraw-v1-2026-11-25/comparison-summary.json`（922,680）與 `tests/parity/fixtures.json`（905,485）。見 files-inventory.md。
- 現役 `src/**/*.gd` 47 檔（Core 12、Classic 1、Godot 34），全部無 `class_name`，只用 `preload` 與 `extends` 互引；>300 行 4 檔：`arena_items.gd` 430、`battle_engine.gd` 371、`arena_view.gd` 328、`settings_panel.gd` 308。
- 圓場核心是 7 層 `extends` 鏈 `arena_engine → arena_opponents → arena_throws → arena_items → arena_combat → arena_damage → arena_shared`；對手 AI 四檔以 static 函式收 `engine` 參數並反呼其底線函式（`arena_opponent_geometry.gd:12,72`）。
- 靜態依賴圖無循環、無雙向；執行期有雙向呼叫（deps-dataflow.md）。Core／Classic 不引用 `src/Godot`、節點或 `Input`。
- 介面直接賦值核心狀態 7 處：`arena_view.gd:137,138,143,203,210`、`arena_match_setup.gd:93`、`classic_view.gd:179,204`。
- 執行期仍讀舊原型資料 `src/arena/data/arena-balance.json`（`arena_shared.gd:4`、`arena_view.gd:11,55`、`export_presets.cfg:8,23`）；`tests/GodotCore/metadata.gd:36-45` 掃 `res://src` 並斷言 `src/arena/shared/balance.ts` 存在。
- `pages.yml` 不跑 npm，跑 import＋10 個 Godot runner（`.github/workflows/pages.yml:64-74`）。
- 多份 wf 文件仍以 aos／Node／`/tmp/aos` 為前提（docs-inventory-legacy.md）；`PROJECT.md:127` 仍寫 TypeScript＋Vite。
- code-map 未列現役 GDScript 20 檔、Godot 測試 35 檔（docs-inventory-codemap.md）。

## 結論留白與缺證據處

本線不下結論。各題未查清者：

- `export_presets.cfg` 的 `src/Godot/*.gd` 是否涵蓋子資料夾（23 檔）：缺 PCK 內容或 Godot 文件佐證。
- GodotUI 各 runner 的檢查數為執行期計數，靜態算不出；`tests/GodotUI/README.md` 寫掃描 44 支腳本、現有 47 支，缺實跑輸出。
- `state-shape.json` 的 writers／readers 以接收者名稱 regex 掃出，未追別名變數；NPC 路徑下 `state` 指向 session 複本未區分。
- `arena_hand.gd:131,149` 修改的 `stones` 是否與核心內部陣列同一參考：未讀透核心實作。
- 測試對介面成員名（`.hand`、`.field` 等約 181 處）的依賴未逐條列。
- `check-tracked-size.ps1` 在 repo 內無引用，呼叫者是否在 repo 外不明。
- 根目錄 README／PROJECT／docs 的寫入者條文只在 aos 部門體系；現役 user.md 未見取代規定。
- `addons/godot_mcp/`（43 支 .gd，第三方）與 `.agents/` 未做逐檔卡，只在 files.json 有列。

## 來源

各產出檔內每則事實附 `路徑:行號` 或指令。共用指令：`git ls-files`、`git show HEAD:<檔> | wc -c/-l`、`git grep -n`、`git log --name-only`、`py -B wf/tools/find_big_lists.py`、`py -B wf/tools/check_anchors.py`、`py -B wf/tools/tabledb.py`。
