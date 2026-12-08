# GDScript 介面層逐檔卡（第 B 批）

逐檔資料在 [gd-cards-ui.json](gd-cards-ui.json)（34 列，欄位見 `columns`）。範圍 `src/Godot/**/*.gd`：根 11、Classic 4、Field 9、Input 2、Layout 5、Pregame 3。函式行號、signal、connect、const、preload、節點建立行由腳本自 `git show HEAD:` 抽出；用途、used_by、狀態存取為人工讀碼與 `git grep`。

## 全域事實
- 34 檔皆無 `class_name`；互相以 `const X = preload("…")` 引用。入口 `scenes/main.tscn:3` → `main.gd`；`export_presets.cfg:8,23` 的 include_filter 寫 `src/Godot/*.gd`，`tools/subset-ui-font.py:18` 以 rglob 掃全部 .gd。
- 本地檔案 IO：`user://arena-input.json`（input_config.gd:7）、`user://arena-layout.json`（arena_layout.gd:22）、`res://src/arena/data/arena-balance.json`（arena_view.gd:11，內容交給核心 `EngineScript.new`）、字型（widgets.gd:38）。input_config.gd:114-125 與 layout_store.gd:98-109 同為 `.tmp` + `rename_absolute` 寫法。
- `:=` 只出現在 Input／Layout／Pregame 共 10 檔（`git grep -c ":="`）；根目錄、Field 無；Classic 用明確型別標註。

## 核心狀態穿透（直接寫字典鍵）
- 直接賦值共 7 處（4 檔）：arena_view.gd:137 `solo.supportedId`、:138 `solo.speed`、:203 `state.speed`、:210 `state.pendingDeliberation.resumeOnChoice = false`；arena_match_setup.gd:93 `ready_state.speed`；classic_view.gd:179,204 `_state.speed`。另 arena_view.gd:143 重指 `state` 參考。
- 經核心函式就地修改：arena_hand.gd:187 `play_card`、:168 `redraw_stones`、:209 `choose_deliberation`；arena_view.gd:198,212 `toggle_arena`、:261 `advance_arena`；arena_match_setup.gd:75 `configure_match(candidate, …)`；classic_view.gd:160,194,214。
- 其餘檔對 state 唯讀（arena_text、arena_controls:99、Field 全部、Classic board／display／effects、opponent_panel、hand_cards、hand_resources）。arena_hand.gd:131,149 的 `stones` 取自 `find_payment` 回傳後被 erase／append（:152-157），缺證據判斷是否與核心內部陣列同一參考。
- arena_view 持有 `engine`／`state`，並把參考交給 `hand.bind`（:146）、`field.present`（:327）、`opponent_panel.present`（:317）；match_setup 與 hand_cards 反向讀 `_view.state`／`hand.engine`。

## 節點樹由誰建
- main.gd:12-20 建 Workspace／Header；arena_view._ready（:53-128）以 `UI.add/button/label` 建 Page→Stage／Sidebar；arena_hand._ready（:45-63）建手牌區；arena_hand.refresh（:220-293）每次清空並重建 Actions／ExchangeActions／Deliberation 按鈕；hand_cards／hand_resources 以 `get_node_or_null` 重用同名按鈕（hand_cards.gd:15、hand_resources.gd:14）。
- arena_layout.install（:34-88）以字串 `view.get("field"|"hand"|"detail"|…)` 讀取23 個 arena_view／arena_hand 成員並 `reparent` 進 11 個面板，隱藏 `Page`（:84）與 hand（:87）；layout_panel.gd:86 以子節點名 `"Cards"` 判斷。
- settings_panel、pregame_panel 在 `_ready` 自建 Window 內容；classic_view._build_ui（:59-149）全程 `.new()`，自帶 `_label/_button/_bar`（:274-299），與 widgets.gd 的 label／button／meter 功能重疊。

## 跨檔私有成員存取
- field_pointer.gd:49 讀 `field._hover`／`field._aim`；layout_gesture.gd 讀寫 `_layout._items／_panels／_surface／_arrange／_save／_reveal_in_dock`；arena_match_setup 與 arena_controls 直接取用 view 的 state／field／hand／layout_host／toggle／feedback／round_number。

## 子資料夾職責（觀察）
- Classic：自有引擎 `src/Classic`，board 繪圖＋透明按鈕、display 靜態查詢、effects 擷取事件繪特效、view 組 UI。
- Field：arena_field 為 Control＋輸入入口，其餘多為 static 繪圖 helper（paint／puppet／equipment／effects／aim）；有狀態的 RefCounted 為 labels、wizards（持 Tween）、pointer。
- Input：input_config（模型＋存檔）、settings_panel（Window）。Layout：host、store、geometry、gesture、panel。Pregame：match_setup（協調並呼叫核心預覽）、pregame_panel（Window）、opponent_panel（Label）。

## 最大檔區段
- arena_view（328）：L53-128 `_ready` 建樹與接線；L130-232 回合／戰前流程；L257-277 `_process` 推進；L279-328 `refresh` 全量渲染。
- classic_view（299）：L59-149 `_build_ui`；L220-271 `_refresh*`。arena_field（299）：L63-91 present；L93-137 投影；L171-216 瞄準；L259-299 `_draw` 組合。
- settings_panel（308）：L69-133 建 UI；L135-163 輸入擷取；L194-304 改鍵／存檔回呼。arena_hand（293）：L173-213 出牌；L220-293 refresh（signature 快取）。arena_layout（279）：L34-88 install；L128-176 面板與選單。

## 跨檔重複與孤兒（附出處）
- `DOCKS = ["bottom","side"]`：arena_layout.gd:13 與 layout_geometry.gd:7。速度 0.25/0.5/1/2/3：arena_view.gd:81、arena_controls.gd:113、input_config.gd:25-26，Classic 另有 `BATTLE_SPEEDS`。
- 卡牌 id 硬編：field_aim.gd:58-81、card_art PATHS（:3-22）、field_equipment.gd:19-62。顏色硬編遍布 Field／Classic／widgets。
- 靜態可變全域：card_art.gd:23 `icons`、field_paint.gd:5 `_unit_rings`。
- 未被使用：`compact_panels.set_compact`（`git grep` 僅命中定義，故 `compact` 恆 false）；`arena_view.small`（:17,131 僅賦值）；`field_effects.INVALID`（:6）；card_button 三個 signal 無 connect，hand_cards.gd:23 令 `draggable=false`。
- 缺證據：tests/ 對各檔的細部用法僅查 preload 路徑，未逐一列出測試對成員名的依賴。
