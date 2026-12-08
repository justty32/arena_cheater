R = r"C:\code\mine\arena_cheater\wf\notes\investigations\arch-refactor-2026-12-08\raw\gdb-data2.py"
NT = "tests/GodotUI/run.gd:56 / pregame_cases.gd:40 / packed.gd:15 以 load(\"res://scenes/main.tscn\") 啟動整個場景"
EXPORT = "export_presets.cfg:8,23 include_filter 含 `src/Godot/*.gd`（無證據顯示 `*` 是否涵蓋子資料夾）"
FONT = "tools/subset-ui-font.py:18 以 rglob(\"*.gd\") 掃 src/Godot 全部字元供字型子集"

D["main.gd"] = {
 "role": "場景根節點：套 theme、建標題列與模式切換鈕，掛載圓場（arena_view）或經典棋盤（classic_view）。",
 "fn": {"_ready": "套 theme、建 Workspace／Header／Title／ModeSwitch，依 --classic 啟動參數選模式", "_switch": "切換按鈕回呼", "show_mode": "設定 mode，arena 直接 new 並 add_child，classic 走 _mount_classic",
        "_remove_content": "移除並 queue_free 目前內容節點", "_mount_classic": "建 ScrollContainer 與 Classic view，configure 後接 mode_requested，掛入 body", "_notification": "應用程式失焦時呼叫 view.pause_on_focus_loss（若有）"},
 "core": ["不直接引用 src/Core；Classic 經 classic_view（內部引用 src/Classic）"],
 "used": ["scenes/main.tscn:3 (ext_resource Script)", "project.godot:14 run/main_scene = scenes/main.tscn", NT, EXPORT],
 "state": {"reads": [], "writes": [], "note": "不碰核心狀態；用 view.has_method(\"pause_on_focus_loss\") 鴨子型別呼叫 (L63)"},
 "sec": ["L1-10 preload 與成員", "L12-20 _ready 建標題列", "L22-43 模式切換與移除內容", "L45-59 掛載經典棋盤", "L61-64 失焦回呼"],
 "notes": ["全部成員 `var mode = \"\"`、`var view` 無型別；L20 讀 OS.get_cmdline_user_args() 的 --classic", "L30 經典模式固定 seed 73021、speed 1.0、mode \"duel\"", "L56 mode_requested 接到 _mount_classic（由 classic_view L174 發出）"]}

D["widgets.gd"] = {
 "role": "共用 UI 工廠與 theme（static 函式集）：add／button／label／box／theme／meter。",
 "fn": {"add": "設 name 並 add_child", "button": "建 Button 並接 pressed 到 action", "label": "建自動換行 Label", "box": "建 StyleBoxFlat（顏色、邊框、圓角、邊距）", "theme": "建共用 Theme，預載字型與 Button／PanelContainer／Label 樣式", "meter": "建無百分比 ProgressBar 並設填色"},
 "core": [],
 "used": ["src/Godot/main.gd:3", "arena_view.gd:3", "arena_hand.gd:3", "arena_controls.gd:3", "compact_panels.gd:3", "hand_cards.gd:6", "hand_resources.gd:3", "Input/settings_panel.gd:7", "Layout/arena_layout.gd:8", "Layout/layout_panel.gd:4", "Pregame/pregame_panel.gd:6", "（均為 `preload(\"res://src/Godot/widgets.gd\")`；tests/ 無直接引用）"],
 "state": {"reads": [], "writes": []},
 "sec": ["L3-6 add", "L8-22 button／label", "L24-46 box／theme（顏色表在 theme 內）", "L48-56 meter"],
 "notes": ["theme() L38 preload 字型 res://assets/fonts/arena-sans-tc.ttf", "theme 內硬編顏色 L40-45（#223532 等）", "經 arena_view 等以 UI.* 使用，名稱慣例：name = id 字串（add 會設 name）", FONT]}

D["card_art.gd"] = {
 "role": "手牌圖示：把 18 個卡牌 id 的 SVG path 以 Image.load_svg_from_string 光柵化並快取為 Texture2D。",
 "fn": {"icon": "依 id 與顏色字串回傳（首次建立並快取在靜態 icons 的）ImageTexture"},
 "core": [],
 "used": ["src/Godot/hand_cards.gd:4 (CardArt.icon at L28)"],
 "state": {"reads": [], "writes": []},
 "sec": ["L3-22 PATHS 表（18 個 id 的 SVG path 字串）", "L23-32 靜態 icons 快取與 icon()"],
 "notes": ["靜態可變全域 `static var icons` L23（快取鍵只用 id，不含 color；color 只在首次建立時使用）", "ids 與核心卡牌 id 對應（sword…deliberate），由 hand_cards L28 傳 data.id／data.color", "若 id 不在 PATHS，path 為空字串仍嘗試 load_svg"]}

D["card_button.gd"] = {
 "role": "可拖曳的手牌按鈕：發出 drag_started／drag_cancelled／drag_finished。",
 "fn": {"_ready": "mouse_filter = PASS", "_input": "追蹤 InputEventScreenTouch 的按下狀態", "_get_drag_data": "條件允許時開始拖曳、發訊號、建 Label 預覽、回傳 hand_id", "_notification": "DRAG_END 時發 drag_cancelled（若未成功）與 drag_finished"},
 "core": [],
 "used": ["src/Godot/hand_cards.gd:3 (CardButton.new at L17)"],
 "state": {"reads": [], "writes": []},
 "sec": ["L3-9 signals 與欄位", "L11-33 輸入與拖曳回呼"],
 "notes": ["hand_cards L23 一律設 draggable = false；git grep drag_started|drag_cancelled|drag_finished -- src tests 只命中本檔（無 connect）", "拖曳回傳 hand_id（int）作為 drag data"]}

D["compact_panels.gd"] = {
 "role": "窄螢幕時各區段可折疊：註冊切換鈕、記錄開合與摘要。",
 "fn": {"register": "建切換鈕、搬到內容之前、登記區段", "set_compact": "切換窄版模式並重套用", "flip": "切換單一區段開合", "show_section": "強制展開", "set_summary": "設定折疊時顯示的摘要", "apply": "依 compact/open 設定切換鈕文字與內容可見性"},
 "core": [],
 "used": ["src/Godot/arena_hand.gd:40 (preload(...).new())", "src/Godot/arena_view.gd:16"],
 "state": {"reads": [], "writes": []},
 "sec": ["L1-12 欄位與 register", "L14-41 set_compact／flip／show_section／set_summary／apply"],
 "notes": ["sections 是 Dictionary id -> {open,toggle,contents,title,summary}", "git grep -n set_compact -- src tests 僅命中本檔定義（L14），無呼叫者；`compact` 只在 arena_hand L239 與 hand_cards L38 被讀，預設 false"]}

D["hand_cards.gd"] = {
 "role": "手牌分頁渲染（static）：建立／重用／移除卡牌按鈕與空格佔位按鈕。",
 "fn": {"show_page": "依目前頁卡牌 instance 同步 row 內按鈕（建、排序、文字、圖示、tooltip、無障礙名）並補空格"},
 "core": ["hand.engine.cards[instance.cardId] (L13)", "hand.engine.find_payment(hand.state, data.cost) (L34) → arena_items.gd:95"],
 "used": ["src/Godot/arena_hand.gd:4,247 (HandCards.show_page)"],
 "state": {"reads": ["hand.engine.cards[cardId] 的 description/id/color/name/subtitle/cost (L13,27-37)", "instance.id/cardId (L12-14)", "hand.selected / hand.panels.compact (L26,38)"], "writes": ["無對核心字典寫入；寫的是按鈕節點屬性（text、icon、modulate…）"]},
 "sec": ["L8-40 建／更新每張卡牌按鈕", "L42-45 移除多餘按鈕", "L47-60 EmptySlot 佔位按鈕"],
 "notes": ["函式吃整個 Hand 物件（無型別參數 `hand`），直接讀其 cards_row／engine／state／selected／panels／select_card", "按鈕 name = \"Card%d\" % instance.id；佔位 name = EmptySlotN，以 Node.INTERNAL_MODE_BACK 加入 (L57)", "L38-39 依 hand.panels.compact 換成精簡文字", "L28 以 `data.id`、`data.color` 取卡圖"]}

D["hand_resources.gd"] = {
 "role": "魔法石列渲染（static）：同步石頭按鈕、選取與鎖定狀態、顏色統計摘要。",
 "fn": {"show_stones": "依持有石頭建／更新 Stone%d 按鈕，移除已消失者，更新摘要 Label"},
 "core": [],
 "used": ["src/Godot/arena_hand.gd:5,256 (HandResources.show_stones)"],
 "state": {"reads": ["stone.color／stone.id（來自 state.stones，由 arena_hand L256 傳入）(L10-22)"], "writes": []},
 "sec": ["L6-22 同步石頭按鈕", "L24-27 移除過期按鈕", "L29-33 顏色統計摘要"],
 "notes": ["按鈕 meta `stone_id` (L17) 作為過期判斷依據；L25 對每個子節點取 get_meta(\"stone_id\") 無預設值", "顏色名與色票取自 arena_text 的 COLORS／TINTS"]}

D["arena_controls.gd"] = {
 "role": "輸入路由器（RefCounted）：建操作設定與 InputConfig、命令按鈕，將輸入事件依命名動作分派到 view/hand/field。另含 static build_result。",
 "fn": {"setup": "建 InputConfig 與 SettingsPanel、設到 field/hand、建四顆命令按鈕、接訊號", "_save_failed": "把存檔錯誤寫到 view.feedback", "release": "卸載時斷開 config 訊號並清參考", "blocked": "戰前視窗/設定/布局編輯中則回傳 true", "_text_focused": "焦點在 LineEdit/TextEdit/SpinBox",
        "open_settings": "開設定視窗", "_settings_changed": "設定視窗開關後清互動並 refresh", "_bindings_changed": "快捷鍵改變後重繪手牌與按鈕文字", "toggle_layout": "切換布局編輯", "on_layout_editing": "布局編輯狀態變動回呼", "capture": "_input 階段：取消拖曳或先處理鍵盤/滑鼠快捷鍵", "handle": "命名動作分派（layout_edit/cancel/camera_reset/page/pause/slot/speed）",
        "build_result": "（static）在 field_wrap 內建結算面板（Winner／Reason／重試／下一場）並把節點存回 owner_view"},
 "core": ["不引用 src/Core；經 view.toggle_battle()／view.set_speed() 間接"],
 "used": ["src/Godot/arena_view.gd:74 (preload(...).build_result)", "src/Godot/arena_view.gd:111 (preload(...).new())"],
 "state": {"reads": ["view.state.get(\"pendingDeliberation\") (L99)"], "writes": ["無寫核心；但 build_result 寫入 view 的成員：result_box/result_title/result_reason (L124-129)，並設 view.field.input_config、view.hand.input_config (L14-15)"]},
 "sec": ["L1-8 成員", "L10-26 setup（建 config/settings/命令鈕/接訊號）", "L28-45 release/blocked/_text_focused", "L47-71 設定與綁定回呼", "L73-84 capture", "L86-121 handle 動作分派", "L123-131 build_result（static）"],
 "notes": ["幾乎所有成員 `var view`、`var config`、`var settings` 無型別", "L12 config = preload(input_config.gd).new() 並 load_settings()；使用 user://arena-input.json（見 input_config）", "L113 速度動作對映表硬編於 handle：speed_025→0.25…speed_3→3.0", "L109-116 slot_1..4 → view.hand.select_slot", "release() 手動斷開 RefCounted 互指循環 (L32 註解)", "L23 UI.button 使用 lambda `func(): view.layout_host.reset_layout()`", "設定視窗與 layout_host 的接線在 arena_view L117-122"]}

D["arena_text.gd"] = {
 "role": "文字與格式化 helper（static）：理由／費用／支付／鬥士詳情／結算／最近投送的中文文案，以及五張文字表。",
 "fn": {"reason": "驗證失敗理由 key → 中文", "cost": "費用字典 → 文字", "payment": "payment_status → 提示文字", "fighter": "以 id 在 state.fighters 找鬥士", "fighter_name": "鬥士名稱（預設「鬥士」）", "result": "寫入勝負標題與說明到兩個 Label", "details": "鬥士詳情多行文字（狀態、裝備、物種特性）", "delivery": "最近投送（latestThrow）說明文字"},
 "core": ["engine.cards[f.weapon].name (L64)、engine.cards[t.itemKind].name (L98)", "engine.balance.get(\"elephantClubBonus\") (L71)"],
 "used": ["src/Godot/arena_hand.gd:7", "arena_view.gd:4", "hand_cards.gd:5", "hand_resources.gd:4", "Field/field_aim.gd:3", "Pregame/arena_match_setup.gd:5", "Pregame/opponent_panel.gd:4", "tests/GodotCore/copy.gd:4 (Text.details L80, Text.delivery L85)"],
 "state": {"reads": ["state.fighters(L34) / winnerId(L43) / resultReason(L45) / supportedId(L51) / time(L58) / latestThrow(L78) / status(L84)", "fighter：id name hp maxHp stamina maxStamina pose buffs dungDamage rootedUntil weapon shield ammo durability species speed baseMaxStamina (L55-72)", "latestThrow：itemKind impact pickup (L79-97)"], "writes": ["result() 只寫傳入的 Label.text (L44-52)"]},
 "sec": ["L3-7 文字表 COLORS／TINTS／POSES／BUFFS／REASONS", "L9-31 reason／cost／payment", "L33-52 fighter／fighter_name／result", "L54-75 details", "L77-98 delivery"],
 "notes": ["COLORS 與 TINTS 同時被 hand_resources 使用；TINTS 值為不帶 # 的十六進位字串", "details 內嵌物種特性表（wolf/deer/elephant/bear/bull）L71，數字讀自 f 與 engine.balance", "result() 直接把「重試會保留起手牌與入場位置。」附加到文字 L52", "是 UI 層唯一以 Label 為參數寫 UI 的文字檔（result）"]}
exec(open(R, encoding="utf-8").read())
