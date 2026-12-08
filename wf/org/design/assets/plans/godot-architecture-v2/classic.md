# 經典模式五檔（S3）

[入口](README.md)｜函式表 [classic-functions.json](classic-functions.json)（42 列）｜依賴邊 [classic-deps.json](classic-deps.json)（10 條）

## 切法

`src/Classic/battle_engine.gd` 共 371 行，有 22 個函式、20 個常數，拆到 `src/sim/classic/` 五檔。除了 engine，其他檔只放 `static func`，參數與原本相同，不需要 ctx，因為經典沒有設定檔。

| 新檔 | 收什麼 | 估計行數 |
|---|---|---|
| `engine.gd` | 實例：`create_battle`、`toggle_battle`、`advance_battle`、`use_cheat`、`_check_outcome`、`_step_battle`；常數 `DEFAULT_SEED`、`MAX_BATTLE_SECONDS`、`CHEAT_*`、`*_REGEN`；轉發常數 `BOARD_SIZE`、`BATTLE_SPEEDS`、`TEAM_NAMES`、`ROLE_NAMES`、`STEP`、`EPSILON` | 約 100 |
| `units.gd` | `STATS`、兩組起始位置、`TEAM_NAMES`、`ROLE_NAMES`、`EPSILON`；`create_units`、`idle_action`、`random`、`add_event`、`find_unit`、`format_amount` | 約 65 |
| `brain.gd` | `MANA_COST`、`STAMINA_COST`；`choose_action`、`finish_action` | 約 65 |
| `combat.gd` | `roll_damage`、`apply_damage`、`launch_projectile`、`advance_projectiles` | 約 70 |
| `grid.gd` | `BOARD_SIZE`、`DIRECTIONS`；`distance`、`has_line_of_sight`、`can_reach_target`、`next_step` | 約 50 |

私有改公開的有兩個：`_find_unit` 改成 `find_unit`，`_format_amount` 改成 `format_amount`。原因是它們被別的檔呼叫。

units 的職責比規格寫的寬。除了數值表與建立，`random`、`add_event`、`idle_action`、`find_unit`、`format_amount`、`EPSILON` 也放這裡。這些都被 engine、brain、combat 共用，units 是它們共同的最低層，所以不另開檔。

## 依賴與無環

```text
common/sim_base → grid → units → combat → brain → engine
```

| 模組 | 依賴 |
|---|---|
| grid | 無 |
| units | sim_base（`next_uint`） |
| combat | units、grid |
| brain | units、grid、combat |
| engine | units、brain、combat、grid、sim_base |

只有 brain→combat 一條要留意：`finish_action` 呼叫 `roll_damage`、`apply_damage`、`launch_projectile`，combat 從不回呼 brain，所以沒有環。腳本已核對。

## 門面（11 個成員，全部是公開 API）

- 方法：`create_battle`、`toggle_battle`、`advance_battle`、`use_cheat`。介面與 `tests/GodotCore/classic.gd`、`parity.gd` 都只用這四個。
- 常數：`BATTLE_SPEEDS`、`BOARD_SIZE`、`CHEAT_COST`、`CHEAT_HEAL`、`CHEAT_STAMINA`、`ROLE_NAMES`、`TEAM_NAMES`。介面透過 `EngineScript.*` 或 `Rules.*` 讀取，是 script 層級的常數存取，所以轉發一定要寫成 `const`，不能寫成屬性。

`classic_view.gd:16` 宣告 `var _engine: EngineScript = EngineScript.new()`，帶型別。engine 必須仍是可 `new()` 的 RefCounted。

## 與 `sim/common` 共用的三樣：逐位元核對

| 項目 | 圓場 | 經典 | 結論 |
|---|---|---|---|
| 步長 | `arena_engine.gd:3` `1.0 / 30.0` | `battle_engine.gd:8` `1.0 / 30.0` | 同一運算式，結果是同一個 double，共用 |
| LCG | `arena_shared.gd:69` `(value * 1664525 + 1013904223) & 0xffffffff`，參數型別 int | `battle_engine.gd:140` `(1664525 * state.rng + 1013904223) & 0xffffffff` | 整數乘法可交換。最大中間值約 7.15e15，小於 2^63，不會溢位。輸入是 int 時逐位元相同，共用 |
| 倍速表 | 核心沒有。介面三處各寫一份，`arena_view.gd:81` 用 `1,2,3` 整數 | `battle_engine.gd:4` `[0.25, 0.5, 1.0, 2.0, 3.0]` | 照經典的值放進 sim_base，經典轉發。圓場介面改用屬於 S4，要先核對字串化 |

LCG 的唯一差異在輸入是 float 時：經典的 `&` 會在執行期報錯，共用版的 int 參數會靜默轉型。`state.rng` 只由 `create_battle` 寫入（:42-47，一定是 int），測試沒有改寫它，所以所有可達狀態都等價。

共用後，經典的 `random` 寫成 `state.rng = SimBase.next_uint(state.rng)`，接著 `return state.rng / 4294967296.0`。鍵名 `rng` 與抽取次序不變。

不共用的有兩樣：seed 正規化與 `random` 本身。seed 正規化兩邊對非有限值的處理不同，經典回 `DEFAULT_SEED`，圓場取 0。`random` 兩邊讀寫的鍵不同，經典是 `rng`，圓場是 `randomState`。

## S3 要改的位置

- 介面 preload 改成 `res://src/sim/classic/engine.gd`：`src/Godot/Classic/classic_board.gd:5`、`classic_display.gd:3`、`classic_view.gd:5`。
- 測試：`tests/GodotCore/run.gd:4`。
- 匯出：`export_presets.cfg:8,23` 把 `src/Classic/*.gd,src/Classic/*.gd.uid` 換成 `src/sim/classic/*.gd,src/sim/classic/*.gd.uid`。
- 工具：`tools/subset-ui-font.py:18` 的資料夾清單移除 `"src/Classic"`，因為 S2 已改成 `"src/sim"`。
- 文件：`src/Classic/README.md` 搬到 `src/sim/classic/README.md`，改其中的 preload 路徑；TS 對照段的相對連結改指 S1 之後舊版 TS 的實際位置。
