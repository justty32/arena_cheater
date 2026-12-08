# Godot 架構 v2：S2–S4 細化

[資產庫](../../README.md)｜規格 [godot-architecture-v2](../../specs/godot-architecture-v2.md)、[佈局與分期](../../specs/godot-architecture-v2-layout.md)

**狀態：架構 v2 已於 2026-12-08 定案；S2、S3 細化完成並寫回規格，S4 細化完成，見 [s4-notes](s4-notes.md)。** 2026-12-08 由細化線產出。以下結論與對帳只談 S2（圓場核心）與 S3（經典）；S1 由另一條細化線負責。全部依 HEAD `3b5aac8` 的原始碼推導，未執行 Godot；S1 提交後已在 HEAD `1c27484` 重跑腳本並校正行號（交接第 2 步已完成）。規格若改動，或 S1 動到 `src/Core`，要先重跑 `scripts/`，再交給 codex。

**實作狀態：S1–S4b 與 S5 文件同步已於 2026-12-08 實作、驗證並 push，各期提交與驗收數字見 [baseline](baseline.md)。** 本資料夾的行號與對照表是實作前的快照，不再維護；等正式站實機確認後連同規格一起封存。

## 結論

**設計可行，依賴無環。** 圓場 23 個模組之間有 89 條依賴邊，經典 6 個模組之間有 10 條，都能排出拓撲序。有一處必須偏離規格字面：`advance_dung_damage` 要放 damage，不放 status，否則 status 與 damage 互相依賴成環。另有幾個函式要明確指定落點才能無環，例如 outcome 必須排在 card_play 之下。見 [deps](deps.md)。

**門面夠用。** 圓場 engine 保留 57 個既有成員：介面在用的 19 個，只有測試在用的 38 個。另新增 `ctx`。經典保留 11 個。改完後，介面不改任何一行呼叫；測試只改 8 處 preload 路徑、metadata 的 1 處字串，以及 3 處傳給 Policy 的引數。見 [ctx 與門面](ctx-facade.md)。

**AI 改寫面是機械替換。** 98 處 `engine.*` 分屬 20 種成員，全部對到 ctx 欄位或規則模組函式。另有一處撞名要先處理：`policy._options` 已有名為 `ctx` 的參數。見 [AI 與測試](ai-and-tests.md)。

**經典可以與圓場共用三樣基礎。** 步長、LCG `next_uint`、倍速表三項逐位元等價，可以共用。seed 正規化與 `random` 兩邊不同，不共用。見 [classic](classic.md)。

**規格要改 11 處。** 最重要的四處：`sim/common` 提前到 S2 建立、規則模組照拓撲序排、只有用到設定的函式才收 ctx、解析檢查改由主控跑。見 [風險與建議](risks-spec.md)。

## 對帳

**圓場（`src/Core` 12 檔）：**

- `grep -c '^func \|^static func '` 合計 115，各檔是 shared 18、damage 12、combat 5、items 31、throws 11、opponents 4、engine 6、policy 7、tactics 8、geometry 6、resources 6、catalog 1。
- [core-functions.json](core-functions.json) 有 139 列，其中函式 115 列。多出的 24 列是任務要求一併列出的 16 個 const 與 8 個實例欄位。

**經典（`battle_engine.gd`）：**

- 函式 22 個，const 20 個。
- [classic-functions.json](classic-functions.json) 有 42 列，兩邊相符。

**門面（`scripts/members.py`）：**

- 掃描範圍是 `src/Godot`、`tests/GodotCore`、`tests/GodotUI`、`tests/parity`，不限接收者的變數名。
- 再與蒐集線的 `tests-fragile.json` 交叉核對，指向 src/Core、src/Classic 的各列都有涵蓋。

## 檔案

<!-- wf-nav -->
| 檔 | 內容 |
|---|---|
| [deps.md](deps.md)、[core-deps.json](core-deps.json) | 無環驗證、拓撲序、指定的六處、反例 |
| [core-functions.json](core-functions.json) | 圓場每個 func、const、var 一列 |
| [ctx-facade.md](ctx-facade.md)、[facade.json](facade.json) | config 欄位與常數、建構方式、門面 69 列、NPC session 寫法 |
| [ai-and-tests.md](ai-and-tests.md)、[ai-rewrite.json](ai-rewrite.json) | AI 98 處的改寫對照、對手模組的切法、測試改動 |
| [classic.md](classic.md)、[classic-functions.json](classic-functions.json)、[classic-deps.json](classic-deps.json) | 經典五檔、依賴、共用核對 |
| [risks-spec.md](risks-spec.md)、[risks.json](risks.json)、[spec-changes.json](spec-changes.json) | 風險 13 列、規格修改建議 11 列 |
| [baseline.md](baseline.md) | S0 測試基準：各 runner 的案例數與檢查數 |
| [task-s2.md](task-s2.md)、[task-s3.md](task-s3.md) | codex 任務書，冷啟動可照做 |
| [codex-sandbox.md](codex-sandbox.md) | codex 沙箱條款，S2、S3、S4b 共用 |
| [s4-notes.md](s4-notes.md)、[s4-view.md](s4-view.md) | S4 結論；拆 view、屬性轉發驗證、去反射 |
| [task-s4a.md](task-s4a.md)、[task-s4b.md](task-s4b.md) | S4a 純搬檔由 Claude 執行；S4b 改寫派 codex |
| [s4-moves.json](s4-moves.json)、[s4-edits.json](s4-edits.json)、[s4-view-members.json](s4-view-members.json) | 34 檔去向；S4a 55 行路徑與 S4b 28 處改寫；view 成員對策 |
| [s4-done-checks.json](s4-done-checks.json)、[s4-risks.json](s4-risks.json) | S4a 5 列、S4b 10 列完成條件；風險 11 列 |
| `task-s1.md`、`s1-notes*.md`、`s1-moves.json`、`s1-edits.json`、`s1-done-checks.json`、`s1-check.py` | S1 細化線產出（本線不建立、不修改） |
| [done-checks.json](done-checks.json)、[edits.json](edits.json) | 任務書的完成條件（S2 11 列、S3 8 列）與改動位置（S2 16 列、S3 8 列） |
| `scripts/` | 產生上述 json 的腳本，在 repo 根目錄用 `py -B` 跑，讀的是 HEAD；S4 用 `gen_s4.py`（會載入 `gen_s4b.py`） |

## 函式表欄位

core-functions.json 的欄位：

| 欄位 | 內容 |
|---|---|
| `src`、`line`、`kind`、`name` | 現在的位置與宣告 |
| `module`、`new_name` | 新檔與新名稱 |
| `renamed` | 私有改公開的標「私有改公開」，共 11 個 |
| `exposure` | 對外程度：ui 19、test 40、internal 80 |
| `needs_ctx` | 是否收 ctx |
| `calls` | 函式體內引用到的核心名稱 |
| `note` | 備註 |

classic-functions.json 的欄位相同，另以 `static` 欄標出是否改成 static。各 deps json 一列是一條邊，欄位是 `from`、`to`、`via`（哪個函式引用哪個名稱）；檔尾附 `topo_order`。

## 交接

1. [spec-changes.json](spec-changes.json) 的 11 條已全數採納，2026-12-08 寫回兩份規格。
2. S1 提交後重跑 `scripts/gen.py`、`gen2.py`、`gen3.py`、`gen4.py`，確認列數與「無環」結論不變，並依 S1 的實際變動校正 edits.json 的行號。2026-12-08 已在 `1c27484` 完成：列數與無環不變，只有 S2-09 由 metadata.gd:37 改為 :38。
3. 再派 [task-s2](task-s2.md)。S2 驗證、提交後，派 [task-s3](task-s3.md)。
4. S3 提交後重跑 `scripts/gen_s4.py`，校正 s4-edits.json 的行號，再執行 [task-s4a](task-s4a.md)；S4a 提交後派 [task-s4b](task-s4b.md)。
