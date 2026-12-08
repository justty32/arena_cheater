D["arena_hand.gd"] = {
 "role": "手牌／付款／換石／謹慎思考選項的 VBoxContainer 控制器：持有選牌狀態、呼叫核心出牌與換石、渲染整個手牌區（委派 hand_cards／hand_resources）。",
 "fn": {"_ready": "建 Cards／Pager／StoneSummary／Upcoming／Effect／Payment／Stones／Actions／ExchangeActions／Deliberation 並註冊折疊區段", "bind": "綁定 engine 與 state、重設頁與選擇並刷新", "card": "回傳目前選取手牌的核心卡牌資料", "clear_choice": "清除選牌、換石、選石", "cancel": "取消並發 feedback", "update_view": "refresh 並發 changed",
        "_refresh_bindings": "快捷鍵變更時重繪", "_binding_label": "取快捷鍵顯示字（無 config 則用後備）", "_total_pages": "總頁數", "select_slot": "依本頁槽位選牌", "change_page": "換頁（必要時取消選牌）", "select_card": "選／取消選牌並自動選石", "_request_confirm": "條件允許時發 confirm_requested", "_play_self": "自身目標牌直接出牌", "auto_pay": "自動選石", "toggle_stone": "切換石頭選取", "begin_exchange": "進入換石模式",
        "confirm_exchange": "呼叫 engine.redraw_stones 並回報", "play": "驗證並呼叫 engine.play_card，發 cast_committed 與回饋文字", "choose": "呼叫 engine.choose_deliberation", "empty": "移除並釋放 row 所有子節點", "refresh": "以 signature 比對決定是否重建整個手牌區（卡牌、頁碼、石頭、按鈕、思考選項、預告牌）"},
 "core": ["engine.find_payment (L130,148 → arena_items.gd:95)", "engine.can_use_cards (L136,230 → arena_items.gd:91)", "engine.redraw_stones (L168 → arena_items.gd:210)", "engine.validate_card_play (L179 → arena_items.gd:239)", "engine.area_spell_targets (L185 → arena_shared.gd:103)", "engine.play_card (L187 → arena_items.gd:290)", "engine.choose_deliberation (L209 → arena_items.gd:188)", "engine.payment_status (L260 → arena_items.gd:117)", "engine.is_resolving_arena (L288 → arena_shared.gd:115)", "engine.known_upcoming_cards (L290 → arena_items.gd:72)", "engine.cards[...] (L75,285,291)"],
 "used": ["src/Godot/arena_view.gd:7 (Hand.new at L89)", "tests/GodotCore/copy.gd:3", "tests/GodotUI/hand_pages_cases.gd:5", "src/Godot/Layout/arena_layout.gd 以 view.get(\"hand\") 及 hand.get(\"cards_row\"/\"pager\"/\"offers\"/\"upcoming\"/\"stone_summary\"/\"payment\"/\"stones_row\"/\"effect\"/\"actions\"/\"exchange_actions\") 讀其成員 (L66-76)", "src/Godot/arena_controls.gd:15,59,77,95,104,111 呼叫 hand.input_config／refresh／cancel／change_page／select_slot", "src/Godot/hand_cards.gd 與 hand_resources.gd 回讀其成員"],
 "state": {"reads": ["state.hand (L73,99,105,121-123,238,247)", "state.stones (L238,256)", "state.status (L121,238,248,255,288)", "state.pendingDeliberation (L109,121,136,177,202,231)", "state.knownUpcomingCount (L238,288)", "state.redrawAvailableAt／state.time (L229)", "state.supportedId (L192)", "state.fighters (L185)", "offer.candidates／offer.resumeOnChoice (L283-286)"],
           "writes": ["無對 state 的直接賦值；以核心函式修改：engine.play_card(state,…) L187、engine.redraw_stones(state,…) L168、engine.choose_deliberation(state,…) L209"],
           "note": "stones 陣列（hand 自有欄位）接收 engine.find_payment 的回傳值 (L131,149)，之後 toggle_stone 對它 erase/append (L152-157)；缺證據判斷該回傳是否與核心內部陣列同一個參考"},
 "sec": ["L1-43 常數、signal、欄位（含 input_config setter L24-31）", "L45-63 _ready 建節點", "L65-90 bind／card／clear_choice／cancel／update_view", "L92-133 快捷鍵標籤、頁數、選槽、換頁", "L135-171 確認／自付／自動付／換石", "L173-213 play／choose（呼叫核心、發 cast_committed）", "L215-293 empty 與 refresh（signature 快取、重建手牌區、預告牌）"],
 "notes": ["signal cast_committed 由 arena_view L92 接到 field.notice_cast（只觸發視覺）", "input_config 為 setter 屬性：以 `has_signal`+`connect(\"changed\", _refresh_bindings)` 字串訊號名連接 (L24-31)", "L40 preload compact_panels 並 register 三區段 (L55,58,61)", "L238-239 signature 陣列包含 state.hand、state.stones 的參考（比對後 duplicate(true) L244）", "L99 PAGE_SIZE=4；L233 slot 標籤取自 binding_label", "refresh 內以 UI.button 重建 Actions／ExchangeActions／Deliberation（每次先 empty）L257-292", "文字為硬編中文（L85,163,170,181-198,261-283）", "未使用 := 推斷（grep ':=' 無命中）"]}

D["arena_view.gd"] = {
 "role": "圓場主視圖（Control）：建整個場景樹與 HUD、持有核心 engine 與 state、驅動 _process 模擬、組裝輸入／布局／戰前面板，並在 refresh() 把狀態渲染成文字與進度條。",
 "fn": {"_exit_tree": "呼叫 controls.release()", "_ready": "建 engine、Page／Stage／Field／Hand／Sidebar 節點樹、接訊號、install_round、建 controls／layout_host／match_setup", "_layout": "依寬度設 small 並 refresh", "start_round": "以 seed 建新核心狀態、套支持者與速度、install_round、match_setup.use_solo", "install_round": "設 state、重建鬥士名單按鈕、bind 手牌", "pregame_open": "戰前面板是否可見", "open_pregame": "開戰前面板", "_edit_seed": "開戰前面板並聚焦 seed", "reset_round": "重試或換下一個 seed 並開戰前面板",
        "_start_pressed": "開始鈕處理（避免與 button_down 重複觸發）", "toggle_battle": "依 status 開戰前面板／重置／暫停繼續", "begin_round": "ready 時開始", "_toggle_active_round": "engine.toggle_arena 並更新文字", "set_speed": "寫 state.speed", "pause_on_focus_loss": "失焦暫停（並改 pendingDeliberation.resumeOnChoice）", "open_details": "展開名冊與詳情區段並聚焦", "support_selected": "ready 時以選中鬥士開戰前面板", "select_fighter": "更新 selected_id", "inspect_target": "field.targeted 回呼", "aim_at": "field.cast_requested 回呼：呼叫 hand.play", "drop_card": "（空）拖放不隱含確認",
        "_input": "轉 controls.capture", "_unhandled_input": "轉 controls.handle", "_process": "running 時 engine.advance_arena 並每 0.1 秒 refresh", "_field_card": "回傳給 field 的目前選牌", "refresh": "把 state 渲染到 Clock／支持者／名冊／詳情／戰報／結算／手牌／field"},
 "core": ["EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH)) (L55) → src/Core/arena_engine.gd", "engine.create_arena (L110,135 → arena_engine.gd:11)", "engine.toggle_arena (L198,212 → arena_engine.gd:47)", "engine.advance_arena (L261 → arena_engine.gd:51)", "engine.is_resolving_arena (L285 → arena_shared.gd:115)"],
 "used": ["src/Godot/main.gd:4 (Arena.new at L33)", "tests/GodotUI/layout_cases.gd:4", "src/Godot/Layout/arena_layout.gd 以 view.get(\"field\"/\"hand\"/\"support_name\"/\"detail\"/\"feedback\"/\"recent\"/\"roster\"/\"support_hp\"/\"logs\"/\"opponent_panel\"/\"toggle\"/\"speed_box\"/\"clock_label\") 與 get_node_or_null(\"Page\") 讀其成員 (L48,66-84,102-107)", "src/Godot/arena_controls.gd 讀寫 view.field/hand/state/feedback/layout_host/result_*／呼叫 view.refresh/set_speed/toggle_battle/reset_round/pregame_open", "src/Godot/Pregame/arena_match_setup.gd 讀寫 view.state/engine/round_number/toggle/field/layout_host，呼叫 install_round/begin_round/refresh"],
 "state": {"reads": ["state.supportedId (L144,290,313)", "state.seed (L159,167,228)", "state.fighters (L151,172,282,287,301-303)", "state.status (L77,175-211,227,260,262,275,283,297)", "state.pendingDeliberation (L184,209,240,275,298,326)", "state.time (L287)", "state.speed (L300)", "state.supportKillRewardStones (L292)", "state.logs (L316,318)", "state.get(...)"],
           "writes": ["solo.supportedId = supported (L137，solo 為 engine.create_arena 回傳字典)", "solo.speed = speed (L138)", "state = ready_state (L143，換掉整個參考)", "state.speed = speed (L203)", "state.pendingDeliberation.resumeOnChoice = false (L210)"],
           "via_engine_mutation": ["engine.toggle_arena(state) L198,L212", "engine.advance_arena(state, …) L261"]},
 "sec": ["L1-47 preload、常數 BALANCE_PATH、成員（約 35 個 UI 節點參考與 controls/layout_host/pregame/match_setup/opponent_panel）", "L49-51 _exit_tree", "L53-128 _ready：L54-55 engine；L56-93 Stage（Clock／SupportSummary／FieldPanel／Controls／Speeds／Delivery／HandPanel）；L94-109 Sidebar（Roster／Inspector／BattleLog／OpponentDetails）；L110-128 install_round 與 controls／layout_host／match_setup 接線", "L130-153 _layout／start_round／install_round", "L155-232 戰前面板與開戰／暫停／速度／失焦／詳情", "L234-255 field 回呼與輸入轉送", "L257-277 _process 與 _field_card", "L279-328 refresh"],
 "notes": ["L11 BALANCE_PATH = res://src/arena/data/arena-balance.json，以 FileAccess 讀 JSON 文字交給 EngineScript.new（核心自己解析）", "L54 get_viewport().gui_embed_subwindows = true", "L17 `var small` 於 L131 賦值，src/Godot 內無其他讀取（git grep \\bsmall\\b）", "L16 panels = compact_panels.new()，register 三區段 (L97,103,105)", "L110 install_round(engine.create_arena(73021)) 硬編 seed", "L71-73,90-93,109,117-121 連接 field／hand／layout_host／controls.settings 的 signal（見 connects）", "L111-116 controls 與 layout_host 以 preload(...).new() 於 _ready 內建", "L125 pregame = match_setup.install(self)；L128 open_initial.call_deferred", "round_number（L15）由 arena_match_setup L95 遞增", "arena_view 是 state 唯一持有者：hand.bind(engine,state)、field.present(engine,state,…)、opponent_panel.present(state)、match_setup 以 _view.state 讀取", "未使用 := 推斷"]}

# ---------------- Classic ----------------
D["Classic/classic_board.gd"] = {
 "role": "經典 8×8 棋盤 Control：以 _draw 畫棋格／棋子／資源條／目標虛線／結算，並為每個單位建一顆透明 Button 供點選與無障礙。",
 "fn": {"_ready": "clip、mouse_filter、resized 接 _place_buttons", "set_reduced_motion": "設減少動態並重繪", "reset_effects": "重置特效並移除所有棋子按鈕", "present": "保存 state/selected、首次建單位按鈕、擺位、擷取特效、重繪", "_pick": "按鈕回呼：發 unit_selected", "_cell": "格寬", "_origin": "棋盤原點", "_place_buttons": "依單位位置/生命設定按鈕位置、可見與 tooltip", "_draw": "畫棋盤、座標字、攻擊目標虛線、棋子、特效、結算覆蓋", "_draw_piece": "畫單一棋子（徽章、資源條、動作弧、動作標籤）", "_caption": "畫帶描邊文字"},
 "core": ["Rules = preload(src/Classic/battle_engine.gd)：Rules.BOARD_SIZE (L9)、Rules.ROLE_NAMES (L137)"],
 "used": ["src/Godot/Classic/classic_view.gd:6 (Board.new at L94)"],
 "state": {"reads": ["state.units（id hp maxHp x y team role hitUntil action…）(L42,76,100,111)", "state.status (L115,153)", "state.elapsed (L130,120)", "state.cheatCount (L120)", "unit[Display.RESOURCE_KEYS[i]]／RESOURCE_MAX_KEYS (L142-143)"], "writes": []},
 "sec": ["L1-35 常數、欄位、_ready、reset_effects", "L38-61 present", "L63-83 幾何與按鈕擺位", "L85-121 _draw", "L123-161 _draw_piece 與 _caption"],
 "notes": ["L16 `Dictionary[String, Button]` 型別字典；有型別宣告風格，使用 `var x: T = …`", "按鈕 self_modulate = TRANSPARENT，繪製與按鈕分離 (L44-46)", "棋盤顏色硬編 L92-96,127,135 等", "L15 `_effects: Effects = Effects.new()`（RefCounted 特效）"]}

D["Classic/classic_display.gd"] = {
 "role": "經典模式純顯示 helper（static）：顏色/文字表、單位查找、目標與中心座標、動作標籤、陣營摘要、作弊阻擋理由。",
 "fn": {"prefers_reduced_motion": "web 環境讀 matchMedia prefers-reduced-motion", "format_time": "秒 → mm:ss", "result_title": "勝負標題", "find_unit": "依 id 找單位", "shot_from": "找某單位發射的投射物", "target_of": "單位目前攻擊目標", "center": "單位格心座標（含移動插值）", "action_progress": "動作進度 0-1", "action_label": "動作文字", "unit_title": "陣營・職業文字", "team_summary": "各陣營存活統計文字", "cheat_blocker": "不能使用藥劑的原因（空字串=可用）"},
 "core": ["EngineScript = battle_engine.gd：TEAM_NAMES (L25,84,98)、ROLE_NAMES (L84)、CHEAT_COST (L113)"],
 "used": ["src/Godot/Classic/classic_board.gd:6", "classic_effects.gd:3", "classic_view.gd:7"],
 "state": {"reads": ["state.winner (L25)", "state.units／projectiles (L30,37)", "state.status／influence (L104-113)", "unit.action（kind duration remaining fromX fromY targetId）、unit.hp maxHp team role x y (L44-98)"], "writes": []},
 "sec": ["L3-9 常數表（TEAM_COLORS／RESOURCE_*／ACTIONS）", "L11-18 JavaScriptBridge 動態偏好", "L20-115 靜態查詢與文字函式"],
 "notes": ["L11-18 使用 Engine.has_singleton(\"JavaScriptBridge\") 與 window.matchMedia（僅 web feature）", "cheat_blocker 含遊戲規則判斷（先後順序：finished→非 running→非友軍→死亡→滿血→影響力不足）"]}

D["Classic/classic_effects.gd"] = {
 "role": "經典棋盤特效（RefCounted）：從 state.events 擷取撞擊事件並在 canvas 上畫投射物、爆發與浮動傷害數字。",
 "fn": {"reset": "清除狀態", "capture": "掃新事件（attack/cast/power/cheat）建立 _impacts 並淘汰過期", "_impact_kind": "決定特效種類", "paint": "畫投射物與撞擊特效與傷害數字", "_projectile": "畫單一投射物", "_burst": "畫撞擊爆發"},
 "core": [],
 "used": ["src/Godot/Classic/classic_board.gd:7 (Effects.new at L15)"],
 "state": {"reads": ["state.events（id kind time targetId sourceId amount）(L20-36)", "state.elapsed (L27,37,55)", "state.projectiles（fromX fromY toX toY targetId startedAt duration kind）(L52,76-86)"], "writes": ["只寫自己的 _impacts／_last_id"]},
 "sec": ["L1-12 常數與欄位", "L14-48 reset／capture／_impact_kind", "L51-117 paint／_projectile／_burst"],
 "notes": ["有狀態（_last_id、_impacts）；以 event.id 單調遞增判斷新事件", "COLORS 表 L4-7；LIFETIME=1.05", "`canvas.draw_*` 於傳入的 Control 上繪製"]}

D["Classic/classic_view.gd"] = {
 "role": "經典模式主視圖（VBoxContainer）：自建控制列、棋盤、側欄，持有經典引擎與 state，_process 推進並 _refresh 渲染。",
 "fn": {"configure": "（由宿主於加入樹前）設定 mode／seed／speed", "_ready": "建 UI、接 resized、開新戰、聚焦開始鈕", "_build_ui": "建標題、狀態、模式鈕、開始／重置／速度鈕、減少動態、棋盤與側欄（陣營/鬥士/資源條/影響力/藥劑/紀事）", "_layout_body": "寬度 <680 時改垂直排列", "_process": "advance_battle 並視需要 refresh", "_notification": "失焦/不可見時暫停（呼叫 _toggle）", "_request_mode": "發 mode_requested", "_new_battle": "create_battle、設 speed、選第一個友軍單位", "_toggle": "開始/暫停（結束則先重置）", "_reset": "seed+1 開新戰", "_set_speed": "寫 state.speed", "_select_unit": "棋盤選取回呼", "_use_cheat": "engine.use_cheat 並顯示回饋", "_refresh": "把 state 渲染到全部 UI", "_refresh_unit": "渲染選取單位資料與資源條", "_refresh_log": "依最新事件 id 更新紀事", "_label": "建 Label helper", "_button": "建 Button helper", "_bar": "建 ProgressBar helper"},
 "core": ["EngineScript = src/Classic/battle_engine.gd；_engine = EngineScript.new() (L16)", "create_battle (L178)", "advance_battle (L160)", "toggle_battle (L194)", "use_cheat (L214)", "EngineScript.BATTLE_SPEEDS (L77)、CHEAT_COST (L139)、CHEAT_HEAL／CHEAT_STAMINA (L141)、BOARD_SIZE (L246)"],
 "used": ["src/Godot/main.gd:5 (Classic.new at L53；configure L55；mode_requested L56)", "tests/GodotUI/run.gd:256"],
 "state": {"reads": ["_state.elapsed／status (L159-161,167,192,221-228)", "_state.speed (L174,200,230)", "_state.units (L181)", "_state.events (L215,262-270)", "_state.cheatCount／influence／maxInfluence (L227,235-237)"], "writes": ["_state.speed = speed (L179,204)"], "via_engine_mutation": ["advance_battle(_state) L160", "toggle_battle(_state) L194", "use_cheat(_state, id) L214"]},
 "sec": ["L1-39 signal、常數 STATUS／MODES、欄位", "L41-57 configure／_ready", "L59-149 _build_ui（標題與控制列 L60-100、棋盤 L94-101、側欄 L105-149）", "L152-170 排版／_process／_notification", "L172-218 動作回呼", "L220-271 _refresh／_refresh_unit／_refresh_log", "L274-299 建節點 helper"],
 "notes": ["完整使用型別標註（`var x: T`，函式參數與回傳型別），與圓場介面檔的無型別風格不同", "motion_preference: Callable = Display.prefers_reduced_motion (L39)，供測試覆寫", "全部節點在 _build_ui 以 .new() 建立，不用場景檔", "L101 motion.button_pressed = motion_preference.call()", "L174 mode_requested(mode, _seed + 1, speed) 由 main.gd _mount_classic 接收", "自有 _label／_button／_bar helper（與 widgets.gd 的 UI.label／button／meter 重複）", "L8-14 STATUS／MODES 文字表"]}

# ---------------- Field ----------------
D["Field/arena_field.gd"] = {
 "role": "圓場畫面 Control：保存投影／縮放／平移，每幀以 _draw 組合 Paint／Effects／Puppet／Labels／Wizards 繪製場地快照，並處理瞄準預覽與指標輸入、發出 cast_requested／targeted／card_dropped。",
 "fn": {"_ready": "建 _venue Node2D、接 draw／mouse_exited／resized／visibility_changed", "present": "接收 engine/state/選取/選牌，重設標籤與巫師、讀 balance 數值、更新投影與預覽", "_update_projection": "計算 center／field_scale 並重繪", "point_of": "字典 → Vector2", "project": "世界座標 → 螢幕", "world_point": "螢幕 → 世界", "actor_scale": "鬥士縮放", "rise_progress": "起身進度", "visual_position": "含擊飛位移的螢幕位置", "body_rect": "鬥士命中框", "bindings": "取輸入設定（無則預設）", "setting": "讀 values 設定值", "reset_camera": "重設視角", "pan_by": "平移", "zoom_at": "以游標為中心縮放",
        "configure_cast": "設定目前選牌與選石", "select_at": "發 targeted", "hover_at": "更新瞄準鎖定與預覽", "_refresh_preview": "呼叫 Aim.inspect 更新 preview", "touch_target": "觸控點選", "confirm_saved_target": "確認已存觸控目標", "confirm_at": "確認施放於游標", "_submit": "preview ok 時發 cast_requested", "handle_action_event": "供外部（controls）轉送鍵盤事件到 _pointer", "_gui_input": "滑鼠/觸控事件轉 _pointer.handle", "_can_drop_data": "（恆 false）", "_drop_data": "（空）", "_notification": "拖曳/失焦時清互動", "leave_field": "重設指標並清 hover", "clear_interaction": "清除保存目標與鎖定", "_draw_venue": "委派 Paint.venue", "notice_cast": "委派 _wizards.notice", "_draw": "依序繪製火炬、陷阱、預覽、效果、鬥士與物品深度排序、箭矢、標籤、巫師、浮動效果、預覽文字"},
 "core": ["engine.balance.get(\"arenaRadius\"/\"throwInset\"/\"trapRadius\"/\"risingDuration\") (L81-85)；engine 由 present 參數傳入"],
 "used": ["src/Godot/arena_view.gd:6 (Field.new at L70)", "tests/GodotCore/geometry.gd:3", "tests/GodotUI/field_controls_cases.gd:4", "src/Godot/arena_controls.gd:14,22,50,62,78,79,96,98,120 呼叫 field.input_config／reset_camera／clear_interaction／handle_action_event", "src/Godot/Layout/arena_layout.gd:48 以 view.get(\"field\") 取得並重定父節點"],
 "state": {"reads": ["state.supportedId (L64)", "state.time (L65,78)", "state.fighters (L79)", "state.traps (L266)", "state.effects (L269)", "state.items (L280)", "state.arrows (L289)", "state.status (L297)", "鬥士欄位 y/id (L278-282)"], "writes": [], "note": "L73 _state = state 保存參考；L65 以 is_same 與 time 回退判斷新戰局"},
 "sec": ["L1-48 signals、preload、欄位（含 _defaults = input_config.new() L18）", "L49-61 _ready", "L63-91 present", "L93-137 投影／座標／鬥士幾何", "L139-169 輸入設定／相機", "L171-216 選取／瞄準／預覽／確認", "L218-257 輸入與通知／離場／清互動", "L253-299 _draw 組合"],
 "notes": ["L18 為預設用 InputConfig.new() 實例（不載入檔案）；真正 config 由 arena_controls 設定 (L14)", "L12,36 以 `preload(...).new()` 建 _wizards／_pointer；L39 Labels.new()", "L20-24 interaction_blocked 為 setter 屬性", "公開欄位 zoom、pan_offset、center、field_scale、radius、sim_time、fighters、preview 被 Field 的 helper 檔直接讀取（如 field.fighters、field.radius、field.sim_time、field._hover／_aim 被 field_pointer 讀 L49）", "field_pointer 讀 field._hover、field._aim（底線欄位）", "field_effects.preview 讀 engine.throw_origin", "L298 硬編 \"七位鬥士已就位 · 選擇你的贏家\"", "未使用 := 推斷"]}

D["Field/field_aim.gd"] = {
 "role": "瞄準（static）：選取最近鬥士、依牌型決定目標字典、呼叫核心驗證並組合預覽結果與文案。",
 "fn": {"pick": "命中框優先，其次深度、距離、ID 挑鬥士", "target": "依 card.target 產生 {fighterId} 或 {x,y}（含吸附）", "inspect": "engine.validate_card_play 並整合分類/顏色/受影響鬥士/訊息"},
 "core": ["engine.validate_card_play (L53 → arena_items.gd:239)", "engine.area_spell_targets (L73 → arena_shared.gd:103)", "engine.preview_throw_contact (L77 → arena_throws.gd:6)", "engine.throw_profiles[card.id] (L81)"],
 "used": ["src/Godot/Field/arena_field.gd:17 (Aim.pick L172、Aim.target L178、Aim.inspect L184)"],
 "state": {"reads": ["state.fighters (L73)", "state.supportedId (L85)", "鬥士 y/id/name (L13-29,80)", "card.id/target/areaRadius/description/name (L58-87)"], "writes": []},
 "sec": ["L9-34 pick", "L36-50 target", "L52-91 inspect（含依 card.id 硬編傷害/增益分類）"],
 "notes": ["L58-68 依卡牌 id 硬編分類：growth/bloodlust=治療增益；lightning/lightning-rain/divine-wrath/spike-pit/stone/pot/dung=傷害；bear-trap 加說明", "L81 硬編 [\"pot\",\"stone\",\"dung\"] 排除投擲傷害提示", "讀 field.setting(\"snap_enabled\"/\"snap_distance\")", "文案含中文硬編"]}

D["Field/field_effects.gd"] = {
 "role": "場上效果繪製（static）：施法預覽環、陷阱、投擲物、箭矢、範圍效果與浮動文字/碎片。",
 "fn": {"_ring": "地面橢圓環", "_clipped_ring": "與場地多邊形相交後繪製", "_marker": "落點十字/叉", "preview": "依牌型繪製預覽圈與落點標記", "traps": "繪製陷阱（bear-trap／spike-pit）", "item": "繪製投擲中/落地物品", "arrow": "繪製箭矢", "area_effect": "範圍法術圈與雷擊", "floating_effect": "法術環、碎片、浮動文字"},
 "core": ["engine.throw_origin (L46 → arena_shared.gd:13)"],
 "used": ["src/Godot/Field/arena_field.gd:10 (Effects.traps／preview／area_effect／item／arrow／floating_effect at L266-294)"],
 "state": {"reads": ["trap：expiresAt armedAt kind (L66-71)", "item：launched landsAt landed weapon (L96-104)", "arrow：vx vy (L110)", "effect：at kind areaRadius color cardId text itemKind (L120-173)", "card.target／throwRange／areaRadius (L44-54)"], "writes": []},
 "sec": ["L9-34 輔助環", "L36-62 preview", "L64-92 traps", "L94-116 item／arrow", "L119-174 area_effect／floating_effect"],
 "notes": ["顏色硬編（GOLD、INVALID、陷阱鋼色等）", "L71 trap.kind == \"bear-trap\" 分支，否則畫 spike-pit", "使用 Geometry2D.intersect_polygons／intersect_polyline_with_polygon (L20,24)", "INVALID 常數 L6 於本檔內未被使用（git grep INVALID -- src/Godot/Field 只命中定義）"]}

D["Field/field_equipment.gd"] = {
 "role": "裝備/道具形狀繪製（static）：依 kind 畫 sword／spear／club／hatchet／shield／bow／stone／pot／dung。",
 "fn": {"shape": "畫多邊形與外框", "draw": "依 kind 在目前 transform 繪製裝備"},
 "core": [],
 "used": ["src/Godot/Field/field_effects.gd:4 (Gear.draw L104、Gear.shape L113、Gear.STEEL)", "src/Godot/Field/field_puppet.gd:4 (Gear.draw L39、Gear.shape、Gear.EDGE)"],
 "state": {"reads": [], "writes": []},
 "sec": ["L9-16 shape", "L19-62 draw（9 種裝備的座標表內嵌在 match 分支）"],
 "notes": ["本檔 preload field_paint (L3)；field_paint 不 preload 本檔", "座標資料以 PackedFloat32Array 字面量內嵌（L22,27,30,33-34,50-51,55,62）", "裝備 kind 字串對應核心 weapon id"]}

D["Field/field_labels.gd"] = {
 "role": "鬥士名牌排版（RefCounted，有狀態）：避開重疊選位置、記錄偏移與穩定時間，繪製名牌與血量/體力條。",
 "fn": {"reset": "清空偏移與穩定計時", "_fit": "夾入邊界", "_penalty": "重疊面積懲罰", "_choose": "選擇名牌位置（沿用上次偏移，否則掃描候選）", "paint": "收集活著鬥士、排序、選位、畫連線/名牌/血量體力條"},
 "core": [],
 "used": ["src/Godot/Field/arena_field.gd:11,39 (Labels.new)", "tests/GodotCore/geometry.gd:4,64,84,88,96,102"],
 "state": {"reads": ["field.fighters：id hp maxHp stamina maxStamina name (L67-107)", "field.sim_time、field.size、field.actor_scale、field.body_rect (L61,72-74,87)"], "writes": ["只寫自己 _offsets／_clear_since／_last_size；繪製呼叫 field.draw_*"]},
 "sec": ["L1-16 欄位與 reset/_fit", "L18-57 _penalty/_choose", "L60-108 paint（名牌、連線、條）"],
 "notes": ["paint 以 `field` 無型別參數呼叫 Control 的 draw_*（L93-107）", "L34 以 sim_time 判斷 0.3 秒穩定回家", "顏色硬編"]}

D["Field/field_paint.gd"] = {
 "role": "場地基礎繪圖（static）：橢圓/文字/場地舞台（venue）/火炬/預覽文字面板/鬥士地面標記與狀態。",
 "fn": {"color": "Variant → Color", "ellipse_points": "橢圓取樣（含單位圓快取）", "ellipse": "畫橢圓填色/邊線", "caption": "畫帶描邊置中文字", "venue": "畫場地全景（看台、沙地、花紋、閘門）", "_gate": "畫閘門與火炬", "flames": "畫火炬火焰（依 sim_time 閃爍）", "preview_text": "畫預覽文字面板", "fighter_ground": "鬥士地面陰影/選取/支持圈/面向/格擋弧", "fighter_status": "定身與增益標籤"},
 "core": [],
 "used": ["src/Godot/Field/arena_field.gd:8 (Paint.venue／flames／fighter_ground／fighter_status／caption／preview_text／FORESHORTENING)", "field_effects.gd:3", "field_equipment.gd:3", "field_puppet.gd:3", "field_wizards.gd:3"],
 "state": {"reads": ["fighter：id hp facing pose rootedUntil buffs(kind) (L149-190)", "field.sim_time (L130,177)", "field.center／radius／field_scale／size／project (L56-103)"], "writes": ["static var _unit_rings（橢圓取樣快取，全域可變 L5）"]},
 "sec": ["L3-5 常數與快取", "L8-53 color／ellipse_points／ellipse／caption", "L56-121 venue／_gate", "L123-133 flames", "L135-146 preview_text", "L149-191 fighter_ground／fighter_status"],
 "notes": ["FORESHORTENING = 0.7071067811865476 (L3)；被 arena_field 與多個 Field 檔作為投影常數", "L5 靜態可變全域 `_unit_rings`", "大量硬編顏色與幾何常數（venue 約 L56-121）", "L83-84 以 fposmod(index*173.17…) 偽隨機沙粒，不用 RNG"]}

D["Field/field_pointer.gd"] = {
 "role": "指標手勢狀態機（RefCounted）：把滑鼠/觸控事件解成選取、平移、縮放、確認並呼叫 field。",
 "fn": {"reset": "清手勢狀態", "handle": "處理 ScreenTouch/ScreenDrag/MouseMotion/按鍵，呼叫 field.leave_field／touch_target／pan_by／hover_at／select_at／zoom_at／confirm_at"},
 "core": [],
 "used": ["src/Godot/Field/arena_field.gd:36 (_pointer.handle at L216,225；_pointer.reset L241)"],
 "state": {"reads": [], "writes": [], "note": "讀 field.interaction_blocked、field.size、field._hover、field._aim、field.bindings()、field.setting(...)（皆 field 的 UI 狀態，非核心）"},
 "sec": ["L3-14 狀態欄位與 reset", "L16-84 handle（觸控 L22-35、拖曳 L36-39、滑鼠移動 L42-51、選取/平移釋放 L52-58、按下 L59-71、縮放 L72-80、確認 L81-83）"],
 "notes": ["讀 field._hover／field._aim 兩個底線欄位 (L49)", "輸入動作名取自 field.bindings().matches(\"select\"/\"pan\"/\"zoom_in\"/\"zoom_out\"/\"confirm\")", "L17 排除 DEVICE_ID_EMULATION 事件", "設定鍵 drag_threshold／invert_wheel 以 field.setting 讀取"]}

D["Field/field_puppet.gd"] = {
 "role": "鬥士骨架/姿勢繪製（static）：依物種與姿勢畫腿、手臂（含雙骨 IK）、頭、身體與手持裝備。",
 "fn": {"_bone": "畫帶外框的骨段", "_leg": "畫腿", "_arm": "解肘並畫手臂與手持裝備", "_head": "依物種畫頭部特徵", "fighter": "計算 transform／姿勢動作並依序畫出整個鬥士"},
 "core": [],
 "used": ["src/Godot/Field/arena_field.gd:9 (Puppet.fighter at L285)"],
 "state": {"reads": ["fighter：pose species weapon facing color shield id lastAttack poseUntil (L80-142)", "field.rise_progress／actor_scale／visual_position／sim_time (L89-97)"], "writes": []},
 "sec": ["L5-9 SKIN 色表（7 物種）", "L12-77 _bone／_leg／_arm／_head", "L79-152 fighter（姿勢參數 L86-135、繪製順序 L136-152）"],
 "notes": ["L100 以 str(data.id).to_int() 偏移步伐相位", "weapon match 內硬編 spear/hatchet/club/bow 抓握 (L117-134)", "未使用 := 推斷"]}

D["Field/field_wizards.gd"] = {
 "role": "場邊巫師（RefCounted，有狀態）：以 Tween 驅動玩家/NPC 出手亮起，計算座位標籤避撞位置，並畫巫師剪影與名標。",
 "fn": {"reset": "kill 所有 tween 並清狀態", "notice": "玩家出手：player_light=1 並 tween 淡出（建於 field.create_tween）", "_fade": "tween 回呼", "observe": "讀 state.opponents[].lastAction，新的 cast 觸發 NPC 亮起 tween", "_fade_npc": "NPC 亮度 tween 回呼", "seat": "（static）座位座標", "figure_scale": "（static）剪影縮放", "_patch": "（static）畫多邊形與外框", "labels": "計算 7 個座位的標籤與剪影位置（讀 state 與 field.fighters）", "_label_position": "（static）找無重疊位置", "reserved_rects": "回傳預留矩形給 Labels", "paint": "畫剪影與名標", "_figure": "畫單一巫師剪影"},
 "core": [],
 "used": ["src/Godot/Field/arena_field.gd:12 (_wizards = preload(...).new())；呼叫 reset L69、observe L74、notice L257、labels L265、reserved_rects L291、paint L292", "tests/GodotUI/field_controls_cases.gd:5 (Wizards.seat L117,127、Wizards.figure_scale L119)"],
 "state": {"reads": ["state.opponents（id name supportedId lastAction.kind／time）(L36-41,68-81)", "state.time (L41)", "state.supportedId（i=0 時 actor 即 state 本身 L70-73）", "field.fighters 的 id/hp/color/name (L72-81,147-148)"], "writes": ["無寫核心；寫自己的 player_light／npc_lights／seen_casts／npc_pulses／pulse"]},
 "sec": ["L1-11 常數(ANGLES/INK/GOLD)與欄位", "L13-52 reset／notice／observe 與 tween", "L54-64 靜態 seat／figure_scale／_patch", "L66-140 labels／_label_position／reserved_rects（避撞）", "L142-175 paint／_figure"],
 "notes": ["在 UI 層持有 Tween（field.create_tween），tween 生命周期由 field 的 Control 擁有", "L70 把 state 當作 actor（玩家資料與對手資料同形：supportedId）", "ANGLES 長度 7；labels 迴圈 1+min(6, opponents.size())", "硬編「你」(L81)"]}

# ---------------- Input ----------------
D["Input/input_config.gd"] = {
 "role": "輸入設定模型（RefCounted）：預設快捷鍵與選項、衝突/交換規則、改鍵、JSON 讀寫（user://arena-input.json）。",
 "fn": {"_init": "設存檔路徑", "matches": "事件是否符合動作綁定", "binding_label": "綁定顯示文字", "accepts_binding": "此動作是否可綁此事件", "conflicting_actions": "衝突的動作", "can_swap": "可否交換", "rebind": "改鍵（可交換）", "restore_binding": "還原單一綁定", "default_binding_event": "合成預設事件", "set_option": "設選項並發 changed", "reset_defaults": "還原全部並發 changed", "save": "原子寫入（.tmp + rename）", "load_settings": "讀檔並驗證版本/綁定/選項後發 changed",
        "_event_code": "事件 → 整數碼（鍵為正、滑鼠按鍵為負）", "_supports": "動作可接受的碼", "_can_share": "select/pan 可共用", "_conflicts": "找衝突", "_proposed_bindings": "計算改鍵結果", "_apply_bindings": "套用並發 changed", "_valid_bindings": "驗證整組", "_load_bindings": "驗證讀入綁定", "_valid_option": "驗證選項", "_is_current_version": "版本檢查", "_save_error": "發 save_failed"},
 "core": [],
 "used": ["src/Godot/Input/settings_panel.gd:6", "src/Godot/Field/arena_field.gd:18 (_defaults = ….new())", "src/Godot/arena_controls.gd:12 (new + load_settings)", "tests/GodotUI/hand_pages_cases.gd:6", "tests/GodotUI/input_config_cases.gd:3", "tests/GodotUI/layout_cases.gd:6", "（arena_hand／arena_layout／layout_gesture／field_pointer 以鴨子型別呼叫 matches／binding_label／values）"],
 "state": {"reads": [], "writes": []},
 "sec": ["L1-48 signals、常數表（ACTION_LABELS L8-17、DEFAULT_BINDINGS L19-27、DEFAULT_VALUES L28-31、OPTION_RANGES L33-37、MOUSE_LABELS L38-44）", "L51-97 公開查詢與改鍵", "L100-148 選項/存檔/讀檔", "L151-248 私有驗證與計算"],
 "notes": ["使用 `:=` 推斷（如 L6-7 `const VERSION := 1`、L51+ `var temporary_path := …`），含 FileAccess／DirAccess／JSON.new", "存檔路徑 user://arena-input.json (L7)，寫 .tmp 再 DirAccess.rename_absolute (L114-125)", "綁定碼編碼：正=KEY_*、負=滑鼠按鍵 (L18 註解)", "load_settings 失敗時回預設，無錯誤訊號", "ACTION_LABELS 與 DEFAULT_BINDINGS 各含 20 個動作 key（slot_1..4, page_*, select, pan, confirm, cancel, zoom_*, camera_reset, layout_edit, pause, speed_*）", "與 arena_controls.handle 的動作名字串（layout_edit／cancel／camera_reset／page_prev／page_next／pause／slot_N／speed_*）為字串契約"]}

D["Input/settings_panel.gd"] = {
 "role": "操作設定視窗（Window）：三個分頁（快捷鍵／滑鼠與瞄準／布局），擷取按鍵、處理衝突與交換、儲存並顯示錯誤。",
 "fn": {"_init": "設為 transient/exclusive、預設隱藏", "configure": "（重）綁定 InputConfig 訊號", "show_settings": "記住焦點並彈出", "set_layout_scale": "同步 UI 比例輸入框", "_ready": "建整個 Window 內容（工具列、TabContainer、擷取列、儲存列）並接訊號", "_input": "擷取按鍵/Esc 處理", "_unhandled_input": "吞掉輸入", "_add_tab": "建分頁捲動容器", "_add_row": "建一列", "_add_spin": "建 SpinBox", "_refresh": "同步按鈕文字與控制項值", "_start_capture": "開始擷取某動作", "_restore_binding": "還原單一綁定", "_try_binding": "驗證/套用/提示衝突", "_swap_binding": "交換", "_clear_capture": "結束擷取", "_reset_input": "還原全部輸入", "_set_option": "設選項並存檔", "_restore_option": "還原選項", "_request_layout_scale": "發 ui_scale_requested", "_save": "呼叫 config.save", "_show_save_error": "顯示存檔錯誤", "_on_visibility_changed": "關閉時還原焦點", "_exit_tree": "清參考"},
 "core": [],
 "used": ["src/Godot/arena_controls.gd:16 (new；L17 add_child、L18 configure、L19 visibility_changed 接線)", "src/Godot/arena_view.gd:119-122 接 ui_scale_requested／layout_reset_requested 與 set_layout_scale"],
 "state": {"reads": [], "writes": [], "note": "只操作 InputConfig（values/rebind/set_option/reset_defaults/save）"},
 "sec": ["L1-30 signals、OPTION_LABELS、欄位", "L32-67 _init／configure／show_settings／set_layout_scale", "L69-133 _ready 建 UI", "L135-163 _input／_unhandled_input", "L166-191 建 UI helper", "L194-304 刷新與擷取/改鍵/存檔回呼", "L305-308 _exit_tree"],
 "notes": ["使用 `:=` 推斷（大量 var := ），無 class_name 但以 `_config: InputConfig` 型別標註使用 preload 常數", "extends Window，theme = Widgets.theme() (L70)", "於 _input 內處理 Esc 與按鍵擷取（L135-158）", "UI 比例（75-200%）在此檔輸入，經 ui_scale_requested 由 arena_view 轉給 layout_host", "Window 設 exclusive/transient，embedded subwindow（arena_view L54 gui_embed_subwindows）"]}

# ---------------- Layout ----------------
D["Layout/arena_layout.gd"] = {
 "role": "圓場布局宿主（Control）：把 arena_view 既有控制項 reparent 進可拖曳/折疊/縮放的浮動或停靠面板，持久化到 user://arena-layout.json。",
 "fn": {"install": "取 view 的各節點、建 Commands、Panels、依 TITLES 建面板並 _fill、隱藏原 Page 與 hand", "_make_commands": "把開始鈕列與速度/時鐘 reparent 進頂部 Commands", "_take": "reparent 節點並重設錨點", "_fill": "把控制項移進面板 body", "_make_panel": "建 layout_panel 並接拖曳/折疊/選單訊號", "_update_menu": "更新選項選單狀態", "_choose_option": "選單項目：拆出/歸位/重設/縮放", "set_editing": "切換編輯模式", "toggle_editing": "切換", "is_editing": "查詢", "cancel_gesture": "取消手勢", "set_ui_scale": "設 UI 比例並存檔", "get_ui_scale": "讀 UI 比例", "reset_layout": "還原全部", "ensure_module": "展開並顯示模組", "_reveal_in_dock": "捲動至模組標題", "_toggle_collapsed": "切換折疊", "_save": "Store.write 並在失敗時發 message", "_arrange": "委派 Geometry.arrange", "_input": "編輯中轉 _gesture.route", "_notification": "失焦/離開/可見性變動取消手勢"},
 "core": ["不引用 src/Core；依賴 arena_view 的具名成員"],
 "used": ["src/Godot/arena_view.gd:113 (preload(...).new()；add_child L114；install L116；訊號 L117-121)"],
 "state": {"reads": [], "writes": [], "note": "不碰核心 state；以 view.get(\"<成員名>\") 讀取 view 的 UI 節點參考（見 nodes），並 reparent 它們；view.call(\"pregame_open\") (L272)"},
 "sec": ["L1-31 signals、TITLES、欄位（save_path = user://arena-layout.json L22）", "L34-88 install（L45 Store.read、L48-52 取 field、L54-62 建 Commands/Panels/Geometry/Gesture、L64-82 建面板並分派控制項）", "L91-126 命令列與 reparent helper", "L128-176 面板與選單", "L179-264 編輯/縮放/重設/保存", "L266-279 _arrange／_input／_notification"],
 "notes": ["使用 `:=`（`var _editing := false` 等）", "L48-82 以字串鍵 view.get(\"field\"/\"hand\"/…) 取 view 與 hand 的成員，再 _fill 進 11 個面板：cards／payment／effect／exchange／roster／inspector／support／log／opponents（bottom／side 為停靠容器）", "L84-87 隱藏 view 的 \"Page\" 節點與 hand", "TITLES 表 11 項 (L14-19)", "狀態字典 `_items` 與 Geometry／Gesture 共享同一參考 (L60-61)", "input_config 欄位由 arena_view L115 賦值"]}

D["Layout/layout_geometry.gd"] = {
 "role": "布局幾何（RefCounted）：計算浮動面板螢幕矩形、停靠內容排序與尺寸、預設停靠位置、並讓 field 填滿剩餘空間。",
 "fn": {"_init": "接收 surface／field／items／panels", "arrange": "reparent 並定位所有面板、套用縮放、fit field、排列兩個停靠", "screen_rect": "相對矩形 → 螢幕矩形（含預設停靠、折疊）", "_arrange_dock": "水平/垂直排列停靠內的模組", "children_of": "依 order 排序的子面板 id", "relative": "螢幕矩形 → 相對矩形", "raise_panel": "把面板移到最上層", "_default_dock_rect": "預設 bottom/side 矩形（窄版另算）", "_fit_field": "設定 field 位置與大小以避開預設停靠"},
 "core": [],
 "used": ["src/Godot/Layout/arena_layout.gd:11 (Geometry.new at L60)", "layout_gesture.gd 經 _geometry 參數使用 (screen_rect／relative／raise_panel／children_of)"],
 "state": {"reads": [], "writes": [], "note": "寫 field（arena_view 的 field panel Control）的 position／size (L145-146)"},
 "sec": ["L1-20 常數與欄位", "L22-41 arrange", "L43-61 screen_rect", "L64-90 _arrange_dock", "L92-111 children_of／relative／raise_panel", "L113-129 _default_dock_rect", "L132-146 _fit_field"],
 "notes": ["本檔的 DOCKS（L7）與 arena_layout.gd L13 重複定義", "硬編門檻 760 寬與 0.38/0.46/0.32 比例 (L58,115-118,135)", "讀 Store.DEFAULTS[id][0] 比較是否為預設矩形（相等性判斷決定預設停靠行為）"]}

D["Layout/layout_gesture.gd"] = {
 "role": "布局拖曳手勢（RefCounted）：從面板標題/縮放把手捕捉設定的平移按鍵，移動或調整尺寸，放開時決定停靠。",
 "fn": {"_init": "接收 layout 與 geometry", "begin": "把手 gui_input 起點：驗證事件與按鍵，建 _gesture 並置頂面板", "route": "編輯中路由取消/滑鼠移動/放開", "_point": "畫布座標 → surface 座標", "_move": "超過門檻後改 item.parent/rect 並 _arrange", "_finish": "放開：判斷停靠、固化 rect、存檔", "_dock_at": "插入停靠並重排 order", "cancel": "還原原狀態"},
 "core": [],
 "used": ["src/Godot/Layout/arena_layout.gd:12 (Gesture.new at L61；begin 接線 L134-135；route L273；cancel L183,198,218)"],
 "state": {"reads": [], "writes": [], "note": "直接讀寫 layout 的私有成員 _layout._items／_panels／_surface／_arrange／_save／_reveal_in_dock (L26-36,74,89,98-113,130-143)；item.parent／rect／order／collapsed 為布局 items 字典"},
 "sec": ["L1-15 欄位", "L17-41 begin", "L43-64 route／_point", "L66-92 _move", "L94-115 _finish", "L117-136 _dock_at", "L138-143 cancel"],
 "notes": ["跨檔存取底線私有成員：_layout._items、_layout._panels、_layout._surface、_layout._arrange()、_layout._save()、_layout._reveal_in_dock", "L23 行內有 tab 縮排在三元運算前（`if config != null \t\telse`）", "取消鍵與平移鍵由 input_config.matches(\"cancel\"／\"pan\") 決定 (L23,47)", "拖曳門檻讀 input_config.values.get(\"drag_threshold\") (L70)"]}

D["Layout/layout_panel.gd"] = {
 "role": "布局面板（Panel）：標題列（標題/選單/折疊鈕）、縮放捲動內容、縮放把手；折疊時顯示摘要。",
 "fn": {"build": "建 Header／Title／Options／Collapse／Scroll／Body／Resize 節點", "present": "套用編輯狀態、折疊、內容縮放", "_summary": "折疊時的標題摘要（取第一個可見 Label 或卡牌數）", "_fit": "依 size 與縮放設定 scroll 位置與縮放"},
 "core": [],
 "used": ["src/Godot/Layout/arena_layout.gd:9 (PanelView.new at L129)", "layout_geometry.gd:4", "layout_gesture.gd:4"],
 "state": {"reads": [], "writes": []},
 "sec": ["L1-20 常數與欄位", "L22-63 build", "L66-80 present", "L82-91 _summary", "L93-103 _fit"],
 "notes": ["L86 以子節點名稱 \"Cards\" 判斷手牌容器 (耦合 arena_hand._ready 建的 Cards 節點名)", "dock 面板 body 是 Control，一般面板是 VBoxContainer (L51)", "scroll.scale = content_scale 實作內容縮放 (L100)"]}

D["Layout/layout_store.gd"] = {
 "role": "布局持久化（static）：版本化 JSON 讀寫 user://arena-layout.json 的相對矩形、父子、順序、縮放、折疊，並驗證/預設。",
 "fn": {"default_item": "依 DEFAULTS 建預設項目", "read": "讀檔並驗證每個欄位，缺省回預設", "_read_json": "讀並檢查版本", "_finite_number": "有限數字判斷", "_decode_rect": "解 4 元素陣列為 Rect2", "valid_scale": "夾 0.75-2.0", "write": "寫 .tmp 再 rename"},
 "core": [],
 "used": ["src/Godot/Layout/arena_layout.gd:10", "layout_geometry.gd:5", "layout_gesture.gd:5", "tests/GodotUI/layout_cases.gd:5"],
 "state": {"reads": [], "writes": []},
 "sec": ["L1-6 常數", "L8-20 DEFAULTS 表（11 項：bottom/side/cards/payment/effect/exchange/roster/inspector/support/log/opponents）", "L23-54 default_item／read", "L57-88 驗證 helper", "L91-109 write"],
 "notes": ["使用 `:=`（如 `var data := _read_json(path)`）", "VERSION=1；寫檔 JSON.stringify 含縮排與排序 (L102-103)", "路徑由 arena_layout 傳入（user://arena-layout.json）", "DEFAULTS 每項為 [Rect2 相對矩形, 父 id, order]"]}

# ---------------- Pregame ----------------
D["Pregame/arena_match_setup.gd"] = {
 "role": "戰前準備協調器（Node）：持有草稿、選項與候選狀態；預覽時呼叫核心 create_arena／configure_match，確認時把候選狀態交給 view.install_round。",
 "fn": {"install": "建 PregamePanel 加入 view 並接 draft_changed／start_requested／visibility_changed", "open_initial": "首次開啟戰前面板", "open": "合併選項並開啟面板", "use_solo": "改為無對手選項並隱藏面板", "_visibility_changed": "關閉時清候選並還焦點，開啟時取消布局手勢，並 clear_interaction／refresh", "_preview": "驗證 seed、建候選 arena、configure_match、更新面板文字", "_commit": "重新預覽，成功後套 speed、更新 round_number、install_round、hide、begin_round"},
 "core": ["_view.engine.create_arena (L70 → arena_engine.gd:11)", "_view.engine.configure_match (L75 → arena_opponents.gd:13)"],
 "used": ["src/Godot/arena_view.gd:8 (MatchSetup.new at L123；install L125；open／use_solo／open_initial；MatchSetup.MAX_EXACT_SEED L171)"],
 "state": {"reads": ["_view.state.seed (L29)", "_view.state.supportedId (L38)", "_view.state.fighters (L39)", "_view.state.speed (L93)", "_view.state.status (L94)", "candidate.opponents／actor.name／actor.supportedId (L80-81)", "fighter.attack／speed (L72-74)"],
           "writes": ["ready_state.speed = _view.state.speed (L93)", "_view.round_number += 1 (L95，view 成員)"],
           "via_engine_mutation": ["engine.configure_match(candidate, options) L75 就地修改 candidate"]},
 "sec": ["L1-15 常數 MAX_EXACT_SEED 與欄位", "L17-46 install／open／use_solo", "L48-57 visibility 回呼", "L59-82 _preview", "L85-99 _commit"],
 "notes": ["使用 `:=`", "L11 預設選項 opponentCount 3、difficulty normal；use_solo 設 opponentCount 0 (L44)", "直接存取 view 的成員：_view.state／engine／toggle／field／layout_host／round_number（L29-96），並呼叫 install_round／begin_round／refresh", "MAX_EXACT_SEED = 9007199254740991 (L6) 亦被 arena_view L171 引用", "seed 文字驗證與長度檢查在此檔 (L62-69)"]}

D["Pregame/opponent_panel.gd"] = {
 "role": "對手資訊 Label：唯讀顯示每位對手的支持鬥士、牌數/石數與最近行動；另提供賭客結果摘要（static）。",
 "fn": {"present": "從 state.opponents 組字串並僅在變化時設 text", "result_summary": "（static）結算時列出勝出賭客"},
 "core": [],
 "used": ["src/Godot/arena_view.gd:10 (OpponentPanel.new L106；present L317；OpponentPanel.result_summary L322)", "src/Godot/Layout/arena_layout.gd:82 以 view.get(\"opponent_panel\") 填入 opponents 面板"],
 "state": {"reads": ["state.opponents（name supportedId hand.size() stones.size() lastAction.text）(L9-17)", "state.winnerId／supportedId (L24-28)", "（TEXT.fighter(state, id) 讀 state.fighters L10）"], "writes": []},
 "sec": ["L7-21 present", "L23-35 result_summary"],
 "notes": ["使用 `:=`", "extends Label 並自帶文案（不經 arena_text）", "L19-20 text 僅在變化時賦值（避免重排）"]}

D["Pregame/pregame_panel.gd"] = {
 "role": "戰前準備視窗（Window）：支持鬥士下拉、seed、對手人數、難度、對手預覽與錯誤，發出 draft_changed／start_requested。",
 "fn": {"_init": "設 name/title/transient/exclusive", "_ready": "建全部表單控制項並接訊號", "open": "填入 seed/人數/難度/鬥士清單並 popup", "_size_for_host": "依宿主大小算視窗大小", "_fit_open_window": "開啟中依宿主調整大小與位置", "draft_options": "回傳目前草稿選項字典", "_opponent_count_changed": "人數改變回呼", "present": "顯示能力文字、對手預覽與錯誤，並控制開始鈕", "_input": "Esc 關閉", "_unhandled_input": "吞掉輸入", "_restore_focus": "關閉後還原焦點"},
 "core": [],
 "used": ["src/Godot/Pregame/arena_match_setup.gd:4 (PregamePanel.new L19)", "src/Godot/arena_view.gd:9 (型別標註 L45、pregame.seed_input L126)"],
 "state": {"reads": ["fighters 陣列的 name／id（由 match_setup 傳入）(L95-100)"], "writes": []},
 "sec": ["L1-23 signals、常數、欄位", "L25-32 _init", "L34-84 _ready 建表單", "L87-123 open／視窗尺寸", "L125-147 draft_options／present", "L150-167 輸入與焦點"],
 "notes": ["使用 `:=`", "L84 get_parent().get_viewport().size_changed.connect(_fit_open_window, CONNECT_DEFERRED) 依賴父節點在 _ready 時已存在", "公開欄位 seed_input 被 arena_view L126 與 match_setup L62 讀取", "DIFFICULTIES [easy,normal,hard] 與 UI 標籤 簡單/普通/困難 並列 (L7,65)", "對手人數 max_value 6.0 (L60)；field_wizards ANGLES 有 7 個座位（1 玩家＋最多 6 對手，L4,69）"]}
