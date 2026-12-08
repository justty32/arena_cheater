# 題 4：測試與工具（總覽與測試目錄）

拆檔：[tools／CI／匯出](tests-tools-ci-export.md)。資料：[tests-inventory.json](tests-inventory.json)（每 runner／suite 一列）、[tests-fragile.json](tests-fragile.json)（重構會斷處 113 列）。

## 1. tests/ 各子目錄
| 目錄 | runner | 案例數與算法 | 啟動 |
|---|---|---|---|
| `tests/GodotCore` | `run.gd` | **103**：`run.gd:36-42` 的 15 個 suite，各檔 `func tests()` 回傳陣列長度加總（snapshots 2、data 3、metadata 6、copy 4、cards 10、resource_edges 4、arena 9、timing 2、trap_lifecycle 4、effects 7、rewards_dung 6、geometry 3、equipment 25、classic 17、parity 1）；`coverage.md` 亦稱實際 103 案 | `godot --headless --path . --script res://tests/GodotCore/run.gd`（可加 `-- --self-test-failure`） |
| 同上 | `opponent_cases.gd` | 8（`:288` 陣列） | `--script res://tests/GodotCore/opponent_cases.gd` |
| 同上 | `opponent_strategy_cases.gd` | 19（scenarios 3、tactics 7、resources 7、replay 2；`--baseline-only` 只跑 3） | `--script …/opponent_strategy_cases.gd [-- --baseline-only｜--self-test-failure｜--benchmark]` |
| 同上 | `opponent_evaluation.gd` | 固定 60 局評估（README 稱，程式未逐行驗證）；輸出 `.tools/opponent-evaluation`（:13） | 本機，不入 CI |
| `tests/GodotUI` | `run.gd` | 4 個 `test_*` ＋線性流程；README 稱 223 項檢查 | `--script res://tests/GodotUI/run.gd` |
| 同上 | `pregame_cases.gd` | 4 個 `test_*`＋流程 | 同形 |
| 同上 | `input_config_cases.gd` | 3 個 `_test_*` | 同形 |
| 同上 | `field_controls_cases.gd` | 3 個 `test_*`＋內聯檢查 | 同形 |
| 同上 | `hand_pages_cases.gd` | 5（`:27-28` 陣列） | 同形 |
| 同上 | `layout_cases.gd` | 單一 `_run` 流程，無可列舉案例陣列（缺：案例數） | 同形 |
| 同上 | `font.gd` | 單一流程（掃全 `res://src` .gd＋balance JSON 的中文字） | 同形 |
| 同上 | `packed.gd` | 單一流程 2 模式 | 需 `--main-pack`，經 `Invoke-GodotHeadless -ProjectPath` 隔離目錄 |
| `tests/e2e` | Playwright | **28**（py 數 `it/test(`；10 個 spec） | `npm run test:e2e`（`playwright.config.ts` 啟 vite port 4173） |
| `tests/parity` | 無 runner（資料）；由 `GodotCore/parity.gd` 讀 | 26 個 case | 隨 core run |
| `tests/simulation` | Vitest | **181**（29 個 `*.test.ts`；與 `coverage.md` 相符） | `npm test`（`vitest run`） |
- GodotUI 的 `integration_controls.gd`、`integration_cards.gd` 是被 `run.gd`／`pregame_cases.gd` 使用的輔助模組，非 runner。
- GodotUI 各 runner 的實際「檢查數」是執行期計數器，靜態無法列出（缺：實跑輸出）。README 的 223／44 支腳本／516 字為文件宣稱，現行 `src` 有 47 支 .gd，是否過期缺實跑證據。
- 舊測試（simulation／e2e）不涵蓋 .gd，CI 不執行；testing.md 稱本輪未跑（缺 native 依賴）。
- 啟動依據：`wf/workflows/dev-env.md`（Invoke-GodotHeadless 三步：`--import`、core、UI）、`tools/GODOT-TOOLS.md`、`.github/workflows/pages.yml:64-74`。`tests/README.md` 表只列 core 與 UI `run.gd`。

## 涵蓋哪些 src（依 preload／路徑；詳見 inventory）
- Core runner：`run.gd:3-4` 載 `arena_engine.gd`、`battle_engine.gd`；`copy.gd:3-4` 載 `Godot/arena_hand.gd`、`arena_text.gd`；`geometry.gd:3-4` 載 `Field/arena_field.gd`、`field_labels.gd`；`metadata.gd:3` 載 `arena_catalog.gd`，且遞迴掃 `res://src` 全檔。靜態閉包 31／47。
- UI runner：`run.gd:56`、`pregame_cases.gd:40`、`packed.gd:15` 載 `scenes/main.tscn` → 閉包涵蓋全部 47 檔；其餘切片 runner 載單檔（field 23、hand 21、input 1、layout 41 檔閉包）。

## 2. parity fixtures
- 檔 `tests/parity/fixtures.json`：905,485 bytes（`git show HEAD: | wc -c`），單行 JSON。頂層：`sourceCommit`（`c9f520f1…`）、`source`、`balanceSha256`、`cases`。
- `cases`（26）：`name`、`kind`（`arena`／`classic`）、`initial`（完整初始 state 快照）、`steps[]`（`command{op,…}`、`result`、`expected` 完整 state）。名稱：`arena-seed-{42,2026,73021}`、`card-<18 張卡 id>`、`redraw-cooldown`、`classic-{duel,melee}-{42,2026}`。`op` 取值：toggle、advance(seconds)、play(target)、choose(index)、redraw(count)、cheat(targetId)。Infinity／NaN 以 `{"$number":"Infinity"}` 表示。
- 產生：`tools/parity-oracle.mjs`（Node 內建 TS 抹除，無 npm；讀 `legacy/web/src`，不存在則 `src`，:10；輸出 `tests/parity/fixtures.json`:85-87；腳本註明不讀 Godot 輸出）。
- 讀取：`tests/GodotCore/parity.gd:3` FIXTURE、`:17` 載入；`:22` 依 `scenario.name` 重建初始（`:65-96` `_setup`）；`:35-62` `_replay` 把 op 對應到 `toggle_arena/advance_arena/find_payment+play_card/choose_deliberation/redraw_stones`（arena）與 `toggle_battle/advance_battle/use_cheat`（classic）；比對用 `run.gd:74 deep_equal`（浮點容差 1e-7、鍵集須相等，值為 null 的鍵除外：`:94-103`）。`balanceSha256` 欄 Godot 端未讀。
- 其他 fixture：`tests/GodotCore/Fixtures/{balance,descriptions,entry,resource}.json`（data.gd:16-17、snapshots.gd:15,24 讀）；`tests/GodotCore/coverage.json`（181 列，無程式讀取）。
