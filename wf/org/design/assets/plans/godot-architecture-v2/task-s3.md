# codex 任務書 S3：經典拆五檔並接上 sim/common

[入口](README.md)｜前置：S2 已提交，`src/sim/common/sim_base.gd` 已存在（含 `STEP`、`SPEEDS`、`next_uint`）

## goal（照抄設定）

> 把 `src/Classic/battle_engine.gd` 拆成 `src/sim/classic/` 的 engine、units、brain、combat、grid 五檔，經典的步長、LCG、倍速表改用 `src/sim/common/sim_base.gd`，並刪除 `src/Classic`。行為、state 鍵、亂數次序、事件文案都不變。下方「完成條件」的每一條指令都得到指定輸出才算完成；中途停下就是未完成。

設定方式與沙箱限制見 [codex-sandbox.md](codex-sandbox.md)：提示詞以 `/goal` 開頭，不可用 `--ephemeral`。

## 完成條件（全部要成立）

[done-checks.json](done-checks.json) 裡 `phase=S3` 的 8 列，每列的 `command` 在 repo 根目錄執行（bash 語法，執行方式見 [codex-sandbox.md](codex-sandbox.md)），輸出都要符合 `expect`。查法：`py -B wf/tools/tabledb.py wf/org/design/assets/plans/godot-architecture-v2/done-checks.json find phase=S3`。

這 8 列檢查的是：

- `src/Classic` 已刪除，6 個新檔都在。
- 四個規則檔都是 static。
- LCG 與步長改用 sim_base。
- 沒有舊路徑。
- 經典門面 11 個成員都在。
- 單檔不超過 300 行，也沒有禁用字與字串呼叫。

新檔尚未追蹤，所以這些檢查用 `grep -rn`。

## 固定條款

- **先讀規矩。** 動手前通讀 `AGENTS.md`、`wf/STRUCTURE.md`、`wf/WORKFLOWS.md`、`wf/workflows/common/` 的 user、conventions、code-map、gotchas，以及 `wf/workflows/refactor/` 兩檔。再讀本資料夾的 README、classic、risks-spec。函式歸屬看 classic-functions.json，用 `py -B wf/tools/tabledb.py <檔> find module=…` 查。
- **分工。** astra 帶隊並親自寫第 2 步，也就是五檔的改寫。sol 做第 1、3、4 步的建目錄、改路徑與刪舊。
- **測試。** 不新增、不改邏輯，只改下面列出的路徑。
- **全程不執行 Godot、Node、npm。** 解析檢查就是主控收件後的第一次 headless 匯入。
- **不改行為。** state 鍵、`rng` 的抽取次序、事件文案、運算式、陳述式次序都不變。`sort_custom` 的 lambda 原樣保留。
- **沙箱。** 照 [codex-sandbox.md](codex-sandbox.md)：`.git` 唯讀，檔案一律用 `apply_patch`，新檔不手寫 `.uid`。不連網。

## 步驟

**1. sol 建目錄。** 建立 `src/sim/classic/`。

**2. astra 寫五檔。** 依 classic.md 的切法與 classic-functions.json 逐列搬：

- **寫檔順序：** grid → units → combat → brain → engine。
- **函式體：** 逐行複製。
- **跨檔呼叫：** 改成 `Grid.`、`Units.`、`Combat.`、`Brain.` 前綴。私有改公開的兩個（`find_unit`、`format_amount`）同步改呼叫端。
- **四個規則檔：** 只放 `static func` 與 `const`。

**engine.gd 的寫法。** 檔頭是 `extends RefCounted`。四個公開方法與 `_check_outcome`、`_step_battle` 保持實例方法。用 `const` 轉發六個名字：`BOARD_SIZE = Grid.BOARD_SIZE`、`BATTLE_SPEEDS = SimBase.SPEEDS`、`TEAM_NAMES = Units.TEAM_NAMES`、`ROLE_NAMES = Units.ROLE_NAMES`、`STEP = SimBase.STEP`、`EPSILON = Units.EPSILON`。若轉發常數無法通過解析，改寫字面值，並加英文註解註明要同步。

其餘規則：

- **`units.random`：** 寫成兩行，`state.rng = SimBase.next_uint(state.rng)`，接著 `return state.rng / 4294967296.0`。
- **不共用的部分：** seed 正規化（`create_battle` 的 :42-44）原樣留在 engine，不共用。
- **preload：** 一律用絕對路徑。常數名固定為 SimBase、Grid、Units、Combat、Brain。
- **註解：** 只用英文。

**3. sol 改路徑。** 照 [edits.json](edits.json) 裡 `phase=S3` 的 8 列逐列改：

- 介面與測試的 preload 共 4 處。
- 匯出設定 2 行。
- 字型工具 1 行。
- README 搬移 1 件。

行號已依 S1 提交後的 HEAD `1c27484` 校正；S2 若再移動行號，用 grep 找。CI 不必改。

**4. sol 刪舊。** 確認第 2、3 步做完後，用 `apply_patch` 刪除整個 `src/Classic`，包括 `battle_engine.gd`、`battle_engine.gd.uid` 與 README。

## 回報

交給主控，內容：

- 新增與刪除的檔案清單。
- done-checks.json 的 S3 共 8 列，逐列貼上指令與輸出。
- 五檔各自的行數。
- 與本計畫不同的地方，逐條附理由。

主控收件後依序：headless 匯入、CI 的 10 支 runner（parity 含經典 4 案）、PCK 驗證（案例數與檢查數要等於[基準](baseline.md)），並把匯入為新 `.gd` 產生的 `.gd.uid` 一起暫存、提交。
