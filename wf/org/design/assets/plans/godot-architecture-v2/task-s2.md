# codex 任務書 S2：圓場核心改成規則模組

[入口](README.md)｜前置：S1 已提交，資料在 `data/`、舊 TS 在 `legacy/web/`

## goal（照抄設定）

> 把 `src/Core` 的圓場核心改寫成 `src/sim/arena` 下的 static 規則模組與單一 engine 門面，並刪除 `src/Core`。行為、state 鍵、亂數次序、日誌文案都不變。下方「完成條件」的每一條指令都得到指定輸出才算完成；中途停下就是未完成。

設定方式與沙箱限制見 [codex-sandbox.md](codex-sandbox.md)：提示詞以 `/goal` 開頭，不可用 `--ephemeral`。

## 完成條件（全部要成立）

[done-checks.json](done-checks.json) 裡 `phase=S2` 的 11 列，每列的 `command` 在 repo 根目錄執行（bash 語法，執行方式見 [codex-sandbox.md](codex-sandbox.md)），輸出都要符合 `expect`。查法：`py -B wf/tools/tabledb.py wf/org/design/assets/plans/godot-architecture-v2/done-checks.json find phase=S2`。

這 11 列檢查的是：

- `src/Core` 已刪除，23 個新檔都在。
- 沒有 extends 鏈，AI 不再拿 engine，規則模組沒有實例函式與欄位，沒有字串呼叫，也沒有舊路徑。
- 單檔不超過 300 行。
- 門面成員一個不缺。
- 沒有 metadata 的禁用字，沒有新增舊碼沒有的中文字。

新檔尚未追蹤，所以這些檢查用 `grep -rn`，不用 `git grep`。

## 固定條款

- **先讀規矩。** 動手前通讀 `AGENTS.md`、`wf/STRUCTURE.md`、`wf/WORKFLOWS.md`、`wf/workflows/common/` 的 user、conventions、code-map、gotchas，以及 `wf/workflows/refactor/` 兩檔。再讀本資料夾的 README、deps、ctx-facade、ai-and-tests、risks-spec。
- **分工。** astra 帶隊並親自寫第 2–4 步，也就是所有 `.gd` 的改寫。sol 做第 1、5、6 步的建目錄、搬檔與改路徑。
- **測試。** 不新增測試，不改測試邏輯，只改下面列出的路徑與引數。
- **全程不執行 Godot、Node、npm。** 解析檢查就是主控收件後的第一次 headless 匯入。
- **不改行為。** state 鍵、亂數抽取次序、日誌與效果文案、運算式、陳述式次序都不變。
- **沙箱。** 照 [codex-sandbox.md](codex-sandbox.md)：`.git` 唯讀，檔案一律用 `apply_patch` 建、改、刪，新檔不手寫 `.uid`。不連網，不碰 repo 以外。

## 步驟

**1. sol 搭骨架。**

- 建立上面的目錄。
- `src/Core/arena_catalog.gd` 原封複製成 `src/sim/arena/catalog.gd`。
- 寫 `sim_base.gd`：`extends RefCounted`，內容只有 `const STEP = 1.0 / 30.0`、`const SPEEDS = [0.25, 0.5, 1.0, 2.0, 3.0]`，以及從 `arena_shared.gd:68-69` 原樣搬來的 `static func next_uint(value: int) -> int`。

**2. astra 寫 config 與 rules。** 依 deps.md 的拓撲序逐檔寫，每個函式依 core-functions.json 的那一列處理：

- 函式體逐行複製。
- 實例欄位 `x` 改成 `ctx.x`。
- 跨模組呼叫改成 `模組常數.新名(…)`。
- `needs_ctx` 欄是「是」的函式，在第一個參數加 `ctx: Config`，呼叫端同步補上。
- 每檔頂端用絕對路徑 preload 依賴，常數名固定為：Config、Catalog、SimBase、Feedback、Geometry、Stones、Status、Equipment、Outcome、Damage、Combat、Deck、Traps、Throws、CardPlay、Setup、Roster、Turn、Policy、Tactics、Candidates、Resources。

這一步有幾處必改：

- `advance_dung_damage` 放 damage，不放 status，否則成環（deps.md）。
- `arena_combat.gd:103` 的 `call("can_equip", …)` 改成 `Equipment.can_equip(…)`。
- `arena_shared.gd:113` 與 `arena_throws.gd:93` 的函式名 Callable 改成 lambda。
- `create_arena` 內的洗牌迴圈原樣保留，不改呼 `shuffle_cards`。
- 不合併重複的函式，不改型別標註，不用 `:=`。
- 註解只用英文。

**3. astra 寫 setup 與 opponents。** AI 四檔照 ai-and-tests.md 改寫：

- 先把 `policy._options` 的 `ctx` 參數改名 `context`，再把 engine 改名 ctx。
- `_opponent_turn` 照 ctx-facade.md 的寫法，session 的做法逐行保留。

**4. astra 寫 engine.gd。**

- `extends RefCounted`，持有 `var ctx: Config`，`_init(source)` 照 ctx-facade.md。
- `toggle_arena`、`advance_arena`、`_step` 由原檔搬來，`_step` 次序照 deps.md 第 6 點。
- 其餘成員照 facade.json 的 `impl` 欄逐列寫。

**5. sol 改路徑。** 照 [edits.json](edits.json) 裡 `phase=S2` 的 16 列逐列改：

- UI 與測試的 preload 共 7 處。
- metadata 2 處。
- Policy 引數 3 處。
- 匯出設定 2 行。
- 字型工具 1 行。
- README 搬移 1 件。

行號已依 S1 提交後的 HEAD `1c27484` 校正；若再有位移，用 grep 找。CI 的 `.github/workflows/pages.yml` 只引用 tests 路徑，不必改。

**6. sol 刪舊。** 確認第 2–5 步做完後，用 `apply_patch` 刪除整個 `src/Core`，包括 12 個 `.gd`、12 個 `.gd.uid` 與 README。

## 回報

交給主控，內容：

- 新增與刪除的檔案清單。
- done-checks.json 的 S2 共 11 列，逐列貼上指令與輸出。
- 每個新檔的行數。
- 與本計畫不同的地方，逐條附理由。

主控收件後依序：headless 匯入、CI 的 10 支 runner、PCK 驗證（案例數與檢查數要等於[基準](baseline.md)），並把匯入為新 `.gd` 產生的 `.gd.uid` 一起暫存、提交。
