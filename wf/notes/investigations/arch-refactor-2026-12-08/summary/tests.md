# 5. 測試現況

[README](README.md)｜明細在 `../tests-inventory.json` 與 `../tests-fragile.json`（113 列）。耦合計數是我用 `git grep` 重算的。

## 規模與 CI

Godot 測試 34 支 .gd、6,969 行：GodotCore 24 支、GodotUI 10 支。其中 12 支是 runner：

- **Core 4 支**：`run.gd` 15 個 suite 共 103 案，其中 parity 1 案重播 26 個 case；`opponent_cases` 8 案；`opponent_strategy_cases` 19 案；`opponent_evaluation` 60 局評估，只在本機跑。
- **UI 8 支**：run、pregame、input、field、hand、layout、font、packed；`integration_*` 2 支是輔助模組。UI 的檢查數是執行期計數，README 記載 run.gd 有 223 項。

CI（`pages.yml:64-74`）跑 import 加 10 支 runner，不跑 `packed.gd` 與 `opponent_evaluation.gd`。舊 Vitest（181 案）與 Playwright（28 案）都不跑。

## 對 src 內部的依賴

| 類型 | 數量 | 最多的檔 |
|---|---|---|
| `res://src` 路徑 | 30 處／14 檔 | metadata 7 |
| 私有 `._x` | 75 處／8 檔 | layout_cases 26、UI run 19、field_controls 10 |
| `get_node`／`find_child` | 45 處／8 檔 | UI run 14 |
| view／hand 成員 | 約 201 處／8 檔 | UI run、integration_controls 各 47 |

依 tests-fragile 的 `target` 欄，牽動測試最多的 src：

- `arena_field.gd`：15 列
- `classic_view.gd`：11 列
- `arena_hand.gd`：8 列
- `arena_engine.gd`：7 列、7 檔
- `arena_layout.gd`：7 列
- `arena-balance.json`：5 檔

另外，Core runner 也 preload 4 個介面檔（`copy.gd:3-4`、`geometry.gd:3-4`）。

## parity 與舊 TS

`tests/parity/fixtures.json`（905,485 B）是 Node 腳本 `tools/parity-oracle.mjs` 跑舊 TS 引擎產生的（:19-21），Godot 端只讀。比對要求鍵集完全相等（null 值的鍵除外），浮點容差 1e-7（`run.gd:94-103`）。因此新增、改名 state 或 fighter 鍵，或改變 RNG 次序、log 文案，26 個 case 都會失敗。本機沒有 Node，等於凍結。

斷言舊 TS 存在的只有 `metadata.gd`：

- :38 斷言 `balance.ts` 存在。
- :50-58 解析 `balance-schema.ts`。
- :167-172 要求 meta 指向的 10 個 TS 與 1 份 wf spec 存在。

`font.gd` 會掃全部 src .gd 的中文字，新增的中文字必須在字型子集內。

## 架構調整的阻力（事實排序）

1. UI 測試直接摸介面內部（私有 75 處加成員約 201 處）。介面改名或改建樹就得跟著改，與「codex 少寫、少跑測試」相衝突。
2. 路徑字串 30 處加 CI 10 條，改法機械。
3. parity 凍結 state 形狀。
4. metadata.gd 綁住舊 TS 與 wf spec（P13）。
5. Core 測試只走 engine API，私有呼叫只有 opponent_cases 6 處。facade 不變時，核心內部重切幾乎不動 Core 測試。
