# S4：介面期的細化結論

[入口](README.md)｜[拆 view 與去反射](s4-view.md)｜任務書 [S4a](task-s4a.md)、[S4b](task-s4b.md)

**依 2026-12-08 定案撰寫。** 全部依 HEAD 的原始碼推導，未執行 Godot。表格放在 json：

- [s4-moves.json](s4-moves.json)：34 檔的搬移。
- [s4-edits.json](s4-edits.json)：S4a 55 行路徑、S4b 28 處改寫。
- [s4-done-checks.json](s4-done-checks.json)
- [s4-risks.json](s4-risks.json)

## 切成兩期

- **S4a：純搬檔與改路徑。** 由 Claude 的 agent 執行，可以用 `git mv`，所以 `.gd.uid` 原樣保留。
- **S4b：改寫。** 拆 view、指令化、去反射、清死碼、settings_panel 減行。派 codex 做，行號以 S4a 之後的路徑為準。

S4a 本身行號不動。兩期各自都能用 10 支 runner 驗收。

## 搬移與路徑

`src/Godot` 的 34 檔照佈局檔的樹落位：

- `main` 放 `src/ui`。
- `widgets` 放 `shared`。
- hand 系 4 檔放 `arena/hand`。
- 資料夾名改小寫，其餘檔名不變。

同資料夾內的相對 preload 不用改。要改的是含 `res://src/Godot/` 的 55 行：

| 範圍 | 行數 |
|---|---|
| src | 38 |
| tests | 13 |
| `scenes/main.tscn` | 1 |
| `export_presets.cfg` | 2 |
| `tools/subset-ui-font.py` | 1 |

`project.godot` 與 `.github/workflows/pages.yml` 沒有命中。S1–S3 會改到下列這幾檔的同一行內容，但都不會移動行號：

- arena_view、Classic 三檔。
- 兩個 UI 測試。
- export、字型工具。

## 指令化

介面寫 state 的 7 處改成呼叫 engine：

- **`arena_view.gd:137`、`:138`、`:203` 與 `arena_match_setup.gd:93`。** 改用新增的 `set_supported(state, fighter_id: String)` 與 `set_speed(state, speed: Variant)`。
- **`:210`。** 改用 S2 已保留的 `keep_deliberation_paused(state)`，外層的 `if state.get("pendingDeliberation")` 保留。
- **`classic_view.gd:179`、`:204`。** 改用經典 engine 新增的 `set_speed(state, speed: float)`。

函式體都只有一行賦值，與現在的直接寫入逐位元相同：

- **不加驗證。** speed 的合法性本來就由 `advance_arena` 檢查；`supportedId` 在呼叫前已由 `TEXT.fighter` 確認。
- **arena 的 speed 參數標 `Variant`。** 標 `float` 的話，會把測試寫入的 int 轉成 float。

這些 setter 在 **S4b 才加**，所以 S2、S3 的門面與 facade.json 都不動，S2 的門面 done-check 也不受影響。setter 和它的呼叫端同期落地，同一輪就由 UI runner 驗證。

## 私有成員與友元檔

`src` 內跨檔存取 `_` 成員的，只有兩組友元檔，共 22 處：

- `layout_gesture` → `arena_layout` 的 `_items`、`_panels`、`_surface`、`_arrange`、`_save`、`_reveal_in_dock`。
- `field_pointer:49` → `arena_field` 的 `_hover`、`_aim`。

其中 `_arrange`、`_save`、`_reveal_in_dock`、`_hover`、`_aim` 可以零成本改成公開名；`_items`、`_panels`、`_surface` 有測試在讀。**本輪全部保留**，只在兩個檔頭加註「同一類別的分檔」，避免只改一半的名字。

測試對私有成員的存取也全部不動，包括：

- `field._wizards`、`field._saved`、`field._saved_target`、`field._state`、`field._update_projection`。
- layout 的 5 個私有成員。
- `classic._state`、`classic._board`、`classic._selected`、`classic._body`、`classic._engine`、`classic._start`、`classic._refresh`。

## 清死碼

**可刪：**

- `arena_field.card_dropped`：沒有 emit。
- `arena_view.drop_card` 及其 connect。
- `arena_view.open_details`：盤點新發現，沒有呼叫者。
- `arena_view.small`：只寫不讀。
- `compact_panels.set_compact`。
- `field_effects.INVALID`。

**不刪：**

- `card_button` 的三個 signal 與拖曳路徑，以及 `draggable`：`hand_pages_cases.gd:101` 會碰到。
- `start_round`：`run.gd:78` 會呼叫。
- `restore_binding`：有 3 處測試呼叫。

`compact` 欄位沒人寫，讀它的分支是死分支，但本輪保留。21 個 signal 中，除了上面列出的幾個，都有 emit 也有 connect。

## 共用存檔：建議不合併

`input_config` 與 `layout_store` 的寫檔流程相同（`.tmp`、`flush`、`get_error`、`rename_absolute`），但有四處不同形：

| 項目 | input_config | layout_store |
|---|---|---|
| `JSON.stringify` 的 `full_precision` | `false` | `true` |
| 讀檔方式 | 先 `file_exists`，再 `get_file_as_string` | `FileAccess.open` |
| 寫檔結果 | 回 `bool`，並發 `save_failed` | 回 `Error` |
| 版本檢查 | 各自的寫法 | 各自的寫法 |

硬要合併就得帶參數，省下約 15 行，卻多一個檔與一個參數。所以本輪不合併，`shared/json_store.gd` 也不建立。

## 倍速表

`arena_view.gd:81` 迴圈的是 `[0.25,0.5,1,2,3]`，按鈕名由 `str(speed)` 組成。改用 `SimBase.SPEEDS` 的話，1、2、3 會變成 1.0、2.0、3.0，Godot 4 的 `str` 會帶出 `.0`，於是按鈕名與「1×」這類文字跟著改變。測試沒有斷言這兩者（`run.gd:85` 用的是索引），所以出錯時沒有測試會擋。**S4 不共用**，保留字面值。

## 300 行

- **settings_panel 308 行，必須處理。** `_add_tab`、`_add_row`、`_add_spin` 三個函式不讀成員，原樣搬到 `shared/widgets.gd`，改名為 static 的 `scroll_tab`、`caption_row`、`spin_box`。settings_panel 降到約 282 行。測試只用 `find_child` 取節點名，因此不受影響。
- **不拆：**
  - `arena_field`（299 行）：刪掉 signal 後是 298 行，而且有測試讀它的 5 個私有成員。
  - `classic_view`（299 行）：指令化是一行換一行，而且有測試讀它的 7 個私有成員。
  - `arena_layout`（279 行）：去反射後行數會減少。
  - `arena_hand`（293 行）：加上 `layout_parts` 後是 298 行。
- **arena_view**：拆完約 190 行。

## 測試影響

只改路徑：13 行，分佈在 8 檔。

- `tests/GodotCore/copy.gd:3-4`、`geometry.gd:3-4`
- `tests/GodotUI/field_controls_cases.gd:4-5`、`hand_pages_cases.gd:5-6`、`input_config_cases.gd:3`、`layout_cases.gd:4-6`、`run.gd:256`

**斷言 0 處要改。** 節點名、節點樹與成員名都不變；session 與 hud 是 RefCounted，不是節點，不會進節點樹。font runner 的腳本數會由 47 變 49，相異中文字數仍要是 516。

## 依賴

S4b 之後，`src/ui` 的 preload 圖有 75 條邊，可以排出拓撲序，沒有環。新加的邊是：

- view → session、hud
- session → arena engine、match_setup、text
- hud → text、widgets、opponent_panel

`src/ui → src/sim` 只剩兩組，都是門面：

- `arena_session` → `sim/arena/engine`
- classic 三檔 → `sim/classic/engine`

view 讀 `data/arena-balance.json` 的那一行，會隨 engine 的建立一起移到 session。這是資料依賴，不是模擬依賴，本輪不動。

## 建議修改規格

1. 刪去「共用存檔」與佈局樹裡的 `shared/json_store.gd`，理由見上節。
2. 「指令化」改寫成：arena 新增 `set_speed`、`set_supported`，並沿用既有的 `keep_deliberation_paused`；經典新增 `set_speed`；在 S4b 加入。
3. 分期表的 S4 拆成 S4a、S4b，並註明 S4a 由 Claude 執行。
4. S4 的風險欄改寫成「倍速表 S4 不共用」。
5. 「拆 view」補一句：節點欄位留在 view，只轉發 4 個狀態欄位與 8 個方法。

風險 11 列見 [s4-risks.json](s4-risks.json)。最需要注意的是解析期不會報、要到執行期才壞的那幾項。
