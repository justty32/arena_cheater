# 邊界、arena／classic 重複與共用

## 1. 介面直接寫核心狀態（src/Godot → state）
| 位置 | 寫入 | 對象 |
|---|---|---|
| `arena_view.gd:137` | `solo.supportedId = supported` | `start_round` 內剛 `create_arena` 的新 state（:135） |
| `arena_view.gd:138` | `solo.speed = speed` | 同上 |
| `arena_view.gd:203` | `state.speed = speed`（`set_speed`） | 現行局 |
| `arena_view.gd:210` | `state.pendingDeliberation.resumeOnChoice = false`（`pause_on_focus_loss`） | 現行局 |
| `Pregame/arena_match_setup.gd:93` | `ready_state.speed = _view.state.speed` | `configure_match` 後的候選 state |
| `arena_view.gd:143` | `state = ready_state`（持有權取代，非改欄位） | view 的 `state` 成員 |
| `Classic/classic_view.gd:179,204` | `_state.speed = …` | 經典 state（`_new_battle`、`_set_speed`） |
- 其餘介面檔對 state 只讀（手牌 `stones`、`selected` 為 `arena_hand.gd` 自己的選取暫存，非 state 鍵：`arena_hand.gd:14-17`）。
- 介面呼叫的核心修改函式（非直接寫）：`toggle_arena`（arena_view:198,212）、`advance_arena`(:261)、`play_card`(arena_hand:187)、`redraw_stones`(:168)、`choose_deliberation`(:209)、`create_arena`(arena_view:110,135；arena_match_setup:70)、`configure_match`(arena_match_setup:75)；經典 `create_battle`(classic_view:178)、`toggle_battle`(:194)、`advance_battle`(:160)、`use_cheat`(:214)。
- 介面讀核心常數／成員：`engine.cards`（arena_hand:75,285,291；arena_text:64,98；hand_cards:13）、`engine.balance`（arena_field:81）、`engine.throw_profiles`（field_aim:81）、`engine.throw_origin`（field_effects:46）、`EngineScript.TEAM_NAMES/ROLE_NAMES/CHEAT_*/BOARD_SIZE/BATTLE_SPEEDS`（classic_display:25,84,98,113；classic_view:77,139,141,246；classic_board:9,137）。
- 介面呼叫核心唯讀驗證：`validate_card_play`、`area_spell_targets`、`preview_throw_contact`（field_aim:53,73,77）。

## 2. 核心引用 Godot／介面
- 核心（Core、Classic）對 `src/Godot`、節點、場景樹、`Input`、`OS`、`Engine`、`get_tree`：**未發現**（grep `res://src/Godot|get_tree|Input\.|OS\.|Engine\.|Node|Control|Viewport` 於 `src/Core src/Classic`，0 命中）。
- 使用的 Godot 引擎層 API：`FileAccess.file_exists/get_file_as_string`、`push_error`、`JSON.parse_string`（`arena_shared.gd:20-26`）；`Vector2`（`arena_opponent_policy.gd:158` `Vector2.ZERO/LEFT/RIGHT/UP/DOWN`）；`Vector2i`（`battle_engine.gd:26-37,162`）；`RefCounted`。
- 路徑字串：`arena_shared.gd:4` `DEFAULT_PATH = "res://src/arena/data/arena-balance.json"`。
- 介面端另有平台 API：`classic_display.gd:12-19` 用 `OS.has_feature("web")`、`Engine.get_singleton("JavaScriptBridge")`（位於 Godot/Classic，不屬核心）。

## 3. arena 與 classic 重複的概念（左 arena｜右 classic）
- 固定步長 `STEP=1.0/30.0`：`arena_engine.gd:3`｜`battle_engine.gd:8`。
- seed 正規化為 uint32：`arena_engine.gd:15-16`（另 `arena_opponents.gd:27`）｜`battle_engine.gd:42-44`。
- LCG（1664525／1013904223）：`arena_shared.gd:68-73`（`next_uint`、`random`）｜`battle_engine.gd:139-141`（`random`）。
- 開始／暫停：`toggle_arena` `arena_engine.gd:47-49`｜`toggle_battle` `battle_engine.gd:55-64`。
- 累積器步進迴圈：`advance_arena:51-59`｜`advance_battle:67-73`（同形：`accumulator+1e-9>=STEP`）。
- 事件日誌：`arena_log` `arena_damage.gd:3`（`logs`，最新在前，上限 10）｜`add_event` `battle_engine.gd:144`（`events`，上限 50）。
- 同名異義 `distance`：`arena_shared.gd:80`（歐氏，`hypot2`）｜`battle_engine.gd:317`（切比雪夫）。
- 數值格式化：`format_hp` `arena_shared.gd:141`｜`_format_amount` `battle_engine.gd:368`。
- 預設 seed 73021：`arena_engine.gd:11`、`arena_view.gd:110`、`main.gd:30`、`classic_view.gd:19,42`；`battle_engine.gd:7` 另有 `DEFAULT_SEED=20261029`。
- 倍速：arena `arena_view.gd:81` 清單 `[0.25,0.5,1,2,3]` 與 `arena_controls.gd:113` 的鍵位對照｜classic `BATTLE_SPEEDS` `battle_engine.gd:4`（`classic_view.gd:77`）。
- 每幀 `minf(delta,0.1)`：`arena_view.gd:261`｜`classic_view.gd:160`。
- 失焦暫停：`arena_view.gd:206`（由 `main.gd:62-64` 呼叫）｜`classic_view.gd:165-169`（自己處理）。
- 時鐘格式：`arena_view.gd:287`（`%02d:%02d`）｜`classic_display.gd:20-21 format_time`。
- 結果文字：`arena_text.gd:42 result`｜`classic_display.gd:24-25 result_title`。
- 按鈕／標籤 helper：`widgets.gd:13`（`UI.button`）｜`classic_view.gd:283` 自帶 `_button`／`_label`（classic 未 preload widgets）。
- 單位（鬥士／棋子）資料：`fighter` 鍵集（arena_engine:31-37）｜`unit` 鍵集（battle_engine:163-170），皆含 id/name/x/y/hp/maxHp/stamina/maxStamina/attack。

## 4. 兩套共用的檔
- 核心層：**無共用檔**（Core 與 Classic 互不引用）。
- 介面層：`Godot/main.gd`（同時掛載兩套，show_mode:25）、`scenes/main.tscn`、`project.godot`；`widgets.gd` 的 `theme()`（main.gd:14）套在根節點，兩套皆繼承（classic 僅在 main 層吃到 theme，未直接 preload）。
- 測試層：`tests/GodotCore/run.gd` 與 `parity.gd` 同時使用兩個核心；`tests/GodotUI/run.gd` 同時走兩種模式。
