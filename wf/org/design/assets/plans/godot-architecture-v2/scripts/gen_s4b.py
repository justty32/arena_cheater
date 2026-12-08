"""S4b design tables: code edits, arena_view members, done checks, risks. Imported by gen_s4.py."""

V, H, L, MS, CV = ("src/ui/arena/arena_view.gd", "src/ui/arena/hand/arena_hand.gd", "src/ui/arena/layout/arena_layout.gd",
                   "src/ui/arena/pregame/arena_match_setup.gd", "src/ui/classic/classic_view.gd")

def e(file, line, before, after, recheck=""):
    return {"phase": "S4b", "file": file, "line": line, "before": before, "after": after, "recheck": recheck}

EDITS = [
 e("src/ui/arena/arena_session.gd", "新檔", "", "extends RefCounted。持有 engine、state、selected_id、round_number、status_before_press、refresh_time 與 _view；收 view 的回合流程與所有對核心的指令，見 s4-view.md"),
 e("src/ui/arena/arena_hud.gd", "新檔", "", "extends RefCounted，只有 static：refresh(view) 收 arena_view.gd:280-328 的函式體，rebuild_roster(view) 收 :148-152"),
 e(V, "5、11、12-15、18、42", "EngineScript、BALANCE_PATH 常數與 engine、state、selected_id、round_number、refresh_time、status_before_press 欄位", "常數移到 session；四個欄位改成轉發到 session 的屬性（型別標註照舊）；refresh_time、status_before_press 移到 session"),
 e(V, "55", "engine = EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH))", "session.setup(self)，在 setup 內建立 engine"),
 e(V, "56", "var page = UI.add(self,VBoxContainer.new(),\"Page\")", "page = UI.add(…)，page 改成成員，供 layout_parts 使用"),
 e(V, "17、131", "var small = false；small = size.x < 790", "刪除（只寫不讀）；_layout 只剩 refresh()"),
 e(V, "73、245-247", "field.card_dropped.connect(drop_card)；func drop_card", "刪除"),
 e("src/ui/arena/field/arena_field.gd", "6", "signal card_dropped(hand_id: int, target: Dictionary)", "刪除（全 repo 沒有 emit）"),
 e(V, "215-224", "func open_details", "刪除（全 repo 沒有呼叫者）"),
 e(V, "134-213、226-243、257-277", "回合流程與指令函式", "函式體移到 session；start_round、install_round、reset_round、toggle_battle、begin_round、set_speed、pause_on_focus_loss、select_fighter 在 view 留一行轉發；其餘按鈕與 signal 直接連 session"),
 e(V, "279-328", "func refresh 的函式體", "func refresh() -> void: Hud.refresh(self)"),
 e(V, "新函式", "", "func layout_parts() -> Dictionary，寫法見 s4-view.md"),
 e(H, "新函式", "", "func layout_parts() -> Dictionary，回傳 cards、payment、effect、exchange 四組節點，次序同 arena_layout.gd:73-77"),
 e(L, "48-87、102-108", "view.get(\"…\") 13 個、hand.get(\"…\") 10 個、\"pager\" in hand、get_node_or_null(\"Page\")", "var parts: Dictionary = view.layout_parts()，依原次序 _fill；_make_commands 改收 parts"),
 e(L, "272", "_view.call(\"pregame_open\")", "_view.pregame_open()"),
 e(V + "→session", "137", "solo.supportedId = supported", "engine.set_supported(solo, supported)"),
 e(V + "→session", "138", "solo.speed = speed", "engine.set_speed(solo, speed)"),
 e(V + "→session", "203", "state.speed = speed", "engine.set_speed(state, speed)"),
 e(V + "→session", "210", "state.pendingDeliberation.resumeOnChoice = false", "engine.keep_deliberation_paused(state)，外層 if 保留"),
 e(MS, "93", "ready_state.speed = _view.state.speed", "_view.engine.set_speed(ready_state, _view.state.speed)"),
 e(CV, "179", "_state.speed = speed", "_engine.set_speed(_state, speed)", "S3 改 :5，行號不變"),
 e(CV, "204", "_state.speed = speed", "_engine.set_speed(_state, speed)", "S3 改 :5，行號不變"),
 e("src/sim/arena/engine.gd", "新函式", "", "func set_speed(state: Dictionary, speed: Variant) -> void: state.speed = speed；func set_supported(state: Dictionary, fighter_id: String) -> void: state.supportedId = fighter_id"),
 e("src/sim/classic/engine.gd", "新函式", "", "func set_speed(state: Dictionary, speed: float) -> void: state.speed = speed"),
 e("src/ui/arena/compact_panels.gd", "14-19", "func set_compact", "刪除（沒有呼叫者）；compact 欄位與讀取它的分支保留"),
 e("src/ui/arena/field/field_effects.gd", "6", "const INVALID", "刪除（沒有引用）"),
 e("src/ui/input/settings_panel.gd", "166-191", "_add_tab、_add_row、_add_spin", "函式體原樣搬到 shared/widgets.gd，改成 static scroll_tab、caption_row、spin_box；呼叫處 :88、90、94、96、99、109、110、111 改成 Widgets.*"),
 e("src/ui/arena/layout/layout_gesture.gd、src/ui/arena/field/field_pointer.gd", "檔頭", "", "英文註解：與 arena_layout／arena_field 同一類別的分檔，允許存取其 _ 成員"),
]

def m(name, kind, used, after, how):
    return {"member": name, "kind": kind, "used_by": used, "after": after, "how": how}

NODE = "留在 view，原樣（組裝者建立的節點）"
MEMBERS = [
 m("field", "var", "layout get；controls 10 種用法；match_setup；UI 測試", "view", NODE),
 m("hand", "var", "layout get；controls；UI 測試", "view", NODE),
 m("support_name", "var Label", "layout get、取 parent", "view", NODE),
 m("detail", "var Label", "layout get、取 parent；run.gd", "view", NODE),
 m("feedback", "var Label", "layout get、reparent；controls 寫 text", "view", NODE),
 m("recent", "var Label", "layout get、reparent；integration_cards", "view", NODE),
 m("roster", "var HFlowContainer", "layout get、reparent；run.gd、integration_cards", "view", NODE),
 m("support_hp", "var ProgressBar", "layout get、reparent", "view", NODE),
 m("logs", "var Label", "layout get、reparent", "view", NODE),
 m("opponent_panel", "var", "layout get、reparent；layout_cases", "view", NODE),
 m("toggle", "var Button", "layout get、取 parent；match_setup；UI 測試 emit", "view", NODE),
 m("speed_box", "var HFlowContainer", "layout get、reparent；run.gd:85", "view", NODE),
 m("clock_label", "var Label", "layout get、reparent、寫屬性", "view", NODE),
 m("layout_host", "var", "controls；match_setup；UI 測試寫 save_path、input_config", "view", NODE),
 m("result_box", "var PanelContainer", "controls.build_result 賦值；UI 測試", "view", "留在 view，原樣（被外部賦值）"),
 m("result_title", "var Label", "controls.build_result 賦值", "view", "留在 view，原樣（被外部賦值）"),
 m("result_reason", "var Label", "controls.build_result 賦值", "view", "留在 view，原樣（被外部賦值）"),
 m("controls", "var", "UI 測試讀 config、settings、edit_button", "view", "留在 view，原樣"),
 m("pregame", "var PregamePanel", "UI 測試", "view", "留在 view，原樣"),
 m("seed_input", "var LineEdit", "integration_controls", "view", "留在 view，原樣"),
 m("state", "var Dictionary", "controls、match_setup 讀；UI 測試讀與巢狀寫入", "session", "view 屬性 get／set 轉發；Dictionary 是參考型別，巢狀寫入與 is_same 都不變"),
 m("engine", "var", "match_setup 呼叫；UI 測試", "session", "view 屬性 get／set 轉發"),
 m("selected_id", "var String", "UI 測試讀", "session", "view 屬性 get／set 轉發"),
 m("round_number", "var", "match_setup 做 +=；UI 測試讀", "session", "view 屬性 get／set 轉發；+= 會先 get 再 set"),
 m("pregame_open", "func", "layout call；controls；UI 測試", "view", "留在 view（只讀 pregame 節點）"),
 m("refresh", "func", "controls、match_setup、signal；UI 測試", "view", "一行轉發到 Hud.refresh(self)"),
 m("toggle_battle", "func", "controls", "session", "view 一行轉發"),
 m("set_speed", "func", "controls；速度按鈕", "session", "view 一行轉發"),
 m("reset_round", "func", "controls.build_result 取 Callable 再 bind", "session", "view 一行轉發；Callable 綁的是 view 的方法"),
 m("install_round", "func", "match_setup", "session", "view 一行轉發"),
 m("begin_round", "func", "match_setup", "session", "view 一行轉發"),
 m("start_round", "func", "run.gd:78", "session", "view 一行轉發"),
 m("select_fighter", "func", "integration_controls；名單按鈕", "session", "view 一行轉發"),
 m("pause_on_focus_loss", "func", "main.gd has_method 後呼叫", "session", "view 一行轉發；has_method 需要 view 上的真方法"),
 m("workspace、stage、sidebar、panels、support、fighter_hp、fighter_stamina、change_support、match_setup", "var", "無外部存取", "view", "留在 view（hud 經 view 讀寫）"),
 m("small、open_details、drop_card", "var／func", "無", "刪", "死碼"),
 m("refresh_time、status_before_press", "var", "無外部存取", "session", "移動，不轉發"),
 m("open_pregame、support_selected、inspect_target、aim_at、_start_pressed、_toggle_active_round、_field_card", "func", "只有 view 內部的按鈕與 signal", "session", "移動，不轉發；按鈕與 signal 直接連 session 的方法"),
 m("_ready、_exit_tree、_layout、_edit_seed、_input、_unhandled_input、_process", "func", "引擎回呼與內部", "view", "留在 view；_process 只呼叫 session.tick(delta)"),
]

UI_SIM = "grep -rn 'res://src/sim' src/ui | grep -v 'src/sim/arena/engine.gd\\|src/sim/classic/engine.gd'"
KEEP = ("py -B -c \"import re;s=open('src/ui/arena/arena_view.gd',encoding='utf-8').read();"
        "n='field hand support_name detail feedback recent roster support_hp logs opponent_panel toggle speed_box clock_label "
        "layout_host result_box result_title result_reason controls pregame seed_input state engine selected_id round_number "
        "pregame_open refresh toggle_battle set_speed reset_round install_round begin_round start_round select_fighter "
        "pause_on_focus_loss layout_parts'.split();print([x for x in n if not re.search(r'^(var|func) '+x+r'\\b',s,re.M)])\"")
CJK = ("py -B -c \"import subprocess,glob,re;o=''.join(subprocess.run(['git','show','HEAD:'+p],capture_output=True).stdout.decode() "
       "for p in subprocess.run(['git','ls-tree','-r','--name-only','HEAD','src/ui'],capture_output=True,text=True).stdout.split() if p.endswith('.gd'));"
       "n=''.join(open(p,encoding='utf-8').read() for p in glob.glob('src/ui/**/*.gd',recursive=True));"
       "c=lambda t:set(re.findall('[\\u4e00-\\u9fff]',t));print(c(n)-c(o))\"")

def checks(moves):
    news = " ".join(sorted(moves.values()))
    same = ("py -B -c \"import subprocess,json;r=json.load(open('wf/org/design/assets/plans/godot-architecture-v2/s4-moves.json',encoding='utf-8'))['rows'];"
            "g=lambda p:subprocess.run(['git','show','HEAD:'+p],capture_output=True,text=True,encoding='utf-8').stdout;"
            "f=lambda t:[l for l in t.splitlines() if 'res://src/' not in l];"
            "print([x['new'] for x in r if f(g(x['old']))!=f(open(x['new'],encoding='utf-8').read()) "
            "or g(x['old']+'.uid')!=open(x['new']+'.uid',encoding='utf-8').read()])\"")
    return [
     ("S4a", "test -e src/Godot && echo LEFT", "無輸出", "src/Godot 已刪"),
     ("S4a", "ls " + news + " 2>&1 | grep -c 'No such'", "0", "34 個新檔都在"),
     ("S4a", same, "[]", "除了含 res://src/ 的行，內容與 HEAD 相同；.gd.uid 原樣搬過來"),
     ("S4a", "grep -rn 'src/Godot' src tests tools scenes export_presets.cfg project.godot .github", "0 行", "沒有舊路徑"),
     ("S4a", "find src/ui -type d | grep '[A-Z]'", "0 行", "資料夾全小寫"),
     ("S4b", "ls src/ui/arena/arena_session.gd src/ui/arena/arena_hud.gd 2>&1 | grep -c 'No such'", "0", "兩個新檔都在"),
     ("S4b", KEEP, "[]", "view 被外部存取的成員名全在，另有 layout_parts"),
     ("S4b", "grep -rnE '(^|[^A-Za-z0-9_])(_?view|_?hand)\\.get\\(\"|_view\\.call\\(\"|get_node_or_null\\(\"Page\"\\)' src/ui", "0 行", "去反射"),
     ("S4b", "grep -rnE '(state|solo)\\.(speed|supportedId) *=[^=]|resumeOnChoice *=[^=]' src/ui", "0 行", "介面不再寫 state 欄位"),
     ("S4b", "grep -cE '^func (set_speed|set_supported)\\b' src/sim/arena/engine.gd src/sim/classic/engine.gd", "arena 2、classic 1", "門面 setter"),
     ("S4b", "grep -rnE 'card_dropped|drop_card|open_details|set_compact|INVALID|var small' src/ui", "0 行", "死碼已刪"),
     ("S4b", "grep -rln 'arena_view.gd' src/ui | grep -v 'src/ui/main.gd'", "0 行", "沒有檔案 preload view，無環"),
     ("S4b", UI_SIM, "0 行", "src/ui 只依賴兩個 engine 門面"),
     ("S4b", "wc -l src/ui/*.gd src/ui/*/*.gd src/ui/*/*/*.gd", "total 以外每行 ≤ 300", "單檔行數"),
     ("S4b", CJK, "set()", "沒有新增舊碼沒有的中文字（font.gd）"),
    ]

def r(sev, what, when, guard):
    return {"severity": sev, "risk": what, "fails_at": when, "guard": guard}

RISKS = [
 r("高", "session、hud 經未標型別的 view 存取成員，打錯名字解析期不報", "執行期", "函式體逐行搬，self 成員前綴 view.；UI 223 檢查涵蓋 refresh 與回合流程"),
 r("高", "layout_parts 的節點次序與原 _fill 次序不同，面板內子節點順序改變", "執行期，layout 測試才看得到", "次序照 arena_layout.gd:73-82 逐項對；done-check 只能查名字，需主控跑 layout runner"),
 r("高", "倍速表改用 SimBase.SPEEDS：1、2、3 變 1.0、2.0、3.0，按鈕名與文字跟著變", "執行期，沒有測試斷言", "S4 不共用，arena_view.gd:81 保留字面值"),
 r("中", "屬性轉發的 session 尚未建立就被讀", "執行期", "session 用欄位初始化 var session = Session.new()，宣告在四個轉發屬性之前"),
 r("中", "按鈕或 signal 改連 session 後，連線次序改變影響同一 signal 的多個處理器", "執行期", "只改連線目標，不改 connect 的先後"),
 r("中", "set_speed 加型別 float 會把測試寫入的 int 轉成 float", "執行期，靜默", "arena 的 set_speed 參數標 Variant，不轉型、不驗證"),
 r("中", "搬檔時 .gd.uid 沒有跟著搬或被重生，uid 改變", "主控匯入時", "done-check 比對 uid 內容與 HEAD 相同"),
 r("中", "export include_filter 漏掉新資料夾", "PCK 驗證", "src/ui/*.gd 的 * 會比對子資料夾；S4a 後主控跑 PCK"),
 r("低", "settings_panel 的三個 builder 搬到 widgets 後名稱撞到既有函式", "解析期", "新名 scroll_tab、caption_row、spin_box，widgets 現有 add、button、label、box、theme、meter"),
 r("低", "arena_hand 加 layout_parts 後為 298 行，接近上限", "done-check", "寫法固定為 5 行；超過就改由 view 直接讀 hand 成員"),
 r("低", "font runner 的腳本數因新增 session、hud 而由 47 變 49", "驗收比對", "基準已註明 font 腳本數可變，相異中文字數仍要 516"),
]

def write(dump, moves):
    dump("s4-view-members.json", "src/Godot/arena_view.gd @ HEAD；子 agent 盤點並經細化線核對",
         ["member", "kind", "used_by", "after", "how"], MEMBERS)
    rows = [{"id": "%s-%02d" % (p, i + 1), "phase": p, "command": c, "expect": x, "meaning": w}
            for i, (p, c, x, w) in enumerate(checks(moves))]
    for p in ("S4a", "S4b"):
        n = 0
        for row in rows:
            if row["phase"] == p:
                n += 1
                row["id"] = "%s-%02d" % (p, n)
    dump("s4-done-checks.json", "細化線設計", ["id", "phase", "command", "expect", "meaning"], rows)
    dump("s4-risks.json", "細化線設計", ["id", "severity", "risk", "fails_at", "guard"],
         [dict({"id": "R4-%02d" % (i + 1)}, **x) for i, x in enumerate(RISKS)])
