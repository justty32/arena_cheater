# codex 任務書 S4b：拆 arena_view、指令化、去反射、清死碼

[入口](README.md)｜前置：S4a 已提交，介面在 `src/ui`｜設計見 [s4-view](s4-view.md)、[s4-notes](s4-notes.md)

**依 2026-12-08 定案撰寫。** 本輪不改 view、hand、field、layout 的任何成員名，不改測試，也不改節點名。

## goal（照抄設定）

> 把 `src/ui/arena/arena_view.gd` 拆成 view、`arena_session`、`arena_hud` 三檔；介面寫 state 的 7 處改呼叫 engine 的 setter；layout 的 23 處字串反射改成具名來源表；刪掉已確認的死碼；`settings_panel.gd` 降到 300 行以內。行為、節點樹、節點名、成員名、文案都不變。下方「完成條件」的每一條指令都得到指定輸出才算完成；中途停下就是未完成。

設定方式與沙箱限制見 [codex-sandbox.md](codex-sandbox.md)：提示詞以 `/goal` 開頭，不可用 `--ephemeral`。

## 完成條件（全部要成立）

[s4-done-checks.json](s4-done-checks.json) 裡 `phase=S4b` 的 10 列，每列的 `command` 在 repo 根目錄執行，輸出都要符合 `expect`。指令是 bash 語法，執行方式見 [codex-sandbox.md](codex-sandbox.md)。

查法：`py -B wf/tools/tabledb.py wf/org/design/assets/plans/godot-architecture-v2/s4-done-checks.json find phase=S4b`。

這 10 列檢查的是：

- 兩個新檔都在。
- view 被外部存取的 34 個成員名全在。
- 已去反射，介面不再寫 state 欄位，兩個門面有 setter。
- 死碼已刪。
- 沒有檔案 preload view。
- `src/ui` 只依賴兩個 engine 門面。
- 單檔不超過 300 行。
- 沒有新增中文字。

## 固定條款

- **先讀規矩。** 動手前通讀 `AGENTS.md`、`wf/STRUCTURE.md`、`wf/WORKFLOWS.md`，`wf/workflows/common/` 的 user、conventions、code-map、gotchas，以及 `wf/workflows/refactor/` 兩檔。再讀本資料夾的 s4-view、s4-notes、codex-sandbox。
- **分工。** astra 帶隊，並親自寫第 1–3 步（view 三檔、layout）。sol 做第 4–6 步。
- **測試。** 不新增、不改任何測試檔。
- **全程不執行 Godot、Node、npm。** 解析檢查就是主控收件後的第一次 headless 匯入。
- **不改行為。**
  - 函式體逐行搬；原本隱含的 `self` 成員，在 session、hud 裡改寫成 `_view.` 或 `view.`。
  - 陳述式次序、signal 的 connect 先後、節點建立次序都不變。
  - 註解只用英文，不新增中文。
- **沙箱。** 照 [codex-sandbox.md](codex-sandbox.md) 辦。新檔用 `apply_patch` 建，不手寫 `.uid`。不連網，不碰 repo 以外。

## 步驟

逐處的改前、改後見 [s4-edits.json](s4-edits.json) 裡 `phase=S4b` 的 28 列。行號以 S4a 之後的檔為準，S4a 不會移動行號。

**1. astra 建 session 與 hud。** 照 s4-view.md 的三檔分工：

- **`arena_session.gd`**
  - `extends RefCounted`。
  - preload 三個檔：`res://src/sim/arena/engine.gd`、`arena_match_setup.gd`、`arena_text.gd`。
  - `setup(view)` 存下 `_view`，並用 `BALANCE_PATH` 建立 engine。
- **`arena_hud.gd`**
  - 只有 static 函式。
  - `refresh(view)` 收 `arena_view.gd:280-328`，`rebuild_roster(view)` 收 `:148-152`。
  - `pregame_open()` 改呼叫 `view.pregame_open()`，`_field_card()` 改呼叫 `view.session.field_card()`。

**2. astra 改 view。**

- 四個欄位改成轉發屬性，寫法見 s4-view.md，`var session = Session.new()` 宣告在它們之前。
- 8 個方法留一行同名轉發。這 8 個方法的名單在 s4-view-members.json，條件是 `how` 欄含「轉發」且 `after=session`。
- `refresh()` 只呼叫 `Hud.refresh(self)`。
- 只在 view 內部使用的按鈕與 signal，直接連 session 的方法。
- `page` 改成成員，新增 `layout_parts()`。
- 倍速迴圈 `[0.25,0.5,1,2,3]` 保留字面值，不改用 SimBase。

**3. astra 改 layout 與 hand。**

- `arena_hand` 新增 `layout_parts()`，寫法固定照 s4-view.md 的 5 行。
- `arena_layout.install` 改用 `view.layout_parts()`，`_fill` 的次序與原本相同。
- `:272` 改成 `_view.pregame_open()`。

**4. sol 指令化。**

- 在 `src/sim/arena/engine.gd` 新增：
  - `set_speed(state: Dictionary, speed: Variant)`
  - `set_supported(state: Dictionary, fighter_id: String)`
- 在 `src/sim/classic/engine.gd` 新增 `set_speed(state: Dictionary, speed: float)`。
- 三個函式的函式體都只有一行賦值，不加任何驗證。
- 7 處呼叫端照 s4-edits.json 改。

**5. sol 清死碼。** 刪除以下項目，其他一律不刪：

- `card_dropped` 及其 connect
- `drop_card`
- `open_details`
- `small`
- `set_compact`
- `INVALID`

**6. sol 處理 settings_panel 與友元檔。**

- **settings_panel。** `_add_tab`、`_add_row`、`_add_spin` 的函式體原樣搬到 `src/ui/shared/widgets.gd`，改成 static 的 `scroll_tab`、`caption_row`、`spin_box`。`Widgets.label` 改呼叫同檔的 `label`。settings_panel 的 8 個呼叫處跟著改。
- **友元檔。** 在 `layout_gesture.gd` 與 `field_pointer.gd` 的檔頭各加一行英文註解，註明它們與 `arena_layout`、`arena_field` 是同一類別的分檔。

## 回報

交給主控，內容：

- 新增的檔與修改的檔。
- S4b 的 10 列完成條件，逐列附上指令與輸出，並註明是用哪種方式執行的。
- 每個改過的 `.gd` 的行數。
- 與本計畫不同的地方，逐條附理由。

主控收件後依序：

1. headless 匯入。
2. CI 的 10 支 runner：案例數與檢查數要等於[基準](baseline.md)，font 的腳本數改為 49，相異中文字仍是 516。
3. PCK 驗證。

都通過後，把匯入為兩個新檔產生的 `.gd.uid` 一起暫存並提交。
