"""Risks and spec-change tables (hand-written content). Run from repo root."""
import json
OUT = "wf/org/design/assets/plans/godot-architecture-v2/"

def dump(name, source, columns, rows):
    json.dump({"contract": "wf-table/1", "source": source, "extracted": "2026-12-08", "columns": columns, "rows": rows},
              open(OUT + name, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)

R = [
 ("執行期", "S2", "engine 測試相容轉發漏寫或拼錯。測試的 engine 變數沒有型別，解析期不報錯，只在呼叫時 SCRIPT ERROR。", "38 個轉發成員，見 facade.json；tests/GodotCore 數百處呼叫", "照 facade.json 逐列寫；完成條件用 grep 對 engine.gd 逐名核對"),
 ("執行期", "S2", "以函式名當 Callable：arena_shared.gd:113 `any(has_pending_dung_tick)`、arena_throws.gd:93 `sort_custom(_contact_before)`。改 static 後是否仍解析成功取決於引擎版本，失敗時可能在執行期才出現。", "兩處", "一律改成 lambda：`func(f): return Status.has_pending_dung_tick(f)`、`func(a, b): return _contact_before(a, b)`；比較器與短路次序不變"),
 ("執行期", "S2", "測試以 `engine.Policy.choose_offer(engine, …)` 呼叫。新 policy 的首參是型別為 Config 的 ctx，傳 engine 會在執行期型別錯誤。", "opponent_cases.gd:261,264；opponent_strategy_replay.gd:45", "三行把第一個引數改成 `engine.ctx`"),
 ("解析或執行期", "S2", "policy._options 已有名為 ctx 的參數（tactics 評估字典）。把 engine 改名 ctx 時會重名；若改錯對象，`ctx.enemies` 等存取會在執行期對 Config 取不存在的屬性。", "arena_opponent_policy.gd:76-135", "先把原 ctx 參數改名 context，再把 engine 改名 ctx"),
 ("執行期", "S2", "轉發函式漏掉預設引數。只有測試靠預設值呼叫，解析期不報錯。", "damage_fighter 三個、apply_health_damage、advance_items 的 _dt、create_arena 的 73021、engine 與 Config 的 source", "轉發簽名逐字複製原簽名首行"),
 ("執行期", "S2/S3", "font.gd 掃描 res://src 全部 .gd 的中文字；新增中文註解會出現子集外的字而失敗。metadata.gd 也禁止 src 內出現 arena-balance-meta、source_locator、source_revision、rationale。", "tests/GodotUI/font.gd:17；tests/GodotCore/metadata.gd:12,41-44", "新檔只搬既有字串，註解用英文且不用上述四個字"),
 ("執行期", "S2", "metadata.gd:38 用字串檢查 `res://src/Core/arena_shared.gd` 在掃描結果內，搬檔後只在執行期失敗。", "tests/GodotCore/metadata.gd:38", "改成 `res://src/sim/arena/config.gd`"),
 ("匯出", "S2/S3", "export_presets.cfg 的 include_filter 仍列 src/Core、src/Classic。.gd 靠 main.tscn 的 preload 閉包仍會匯出，但兩行過時；舊 .gd.uid 若沒刪，新的 .uid 也要由匯入產生後提交。", "export_presets.cfg:8,23；src/Core/*.gd.uid 12 檔、src/Classic 1 檔", "兩期各改對應片段；刪 .gd 時一併刪 .gd.uid；主控匯入後把新 .uid 納入提交；S2 收尾加跑 PCK"),
 ("行為", "S2", "NPC session 是 actor 的深拷貝。play_card 內的 apply_health_damage 讀 session.supportedId（=actor 支持者）與 session 上不存在的 opponents。這是現有行為，改寫時不要順手修。", "arena_opponents.gd:64-93；arena_damage.gd:142-155", "逐行保留；任務書明列不改"),
 ("解析", "S2/S3", "`const STEP = SimBase.STEP` 這類轉發常數與 `_init(source = Config.DEFAULT_PATH)` 預設值依賴常數運算式。", "engine.gd 的 STEP、COLORS、Policy；classic engine 的 BOARD_SIZE、BATTLE_SPEEDS、TEAM_NAMES、ROLE_NAMES、EPSILON", "解析失敗時退回寫字面值，與來源常數並列並加註同步"),
 ("執行期", "S2", "`call(\"can_equip\")` 改成 `Equipment.can_equip(…)` 之後變成解析期檢查，屬改善；但 call 回 Variant、直呼回 bool，在 `and` 鏈中結果相同。", "arena_combat.gd:103", "照改，不另加轉型"),
 ("工具", "S2/S3", "tools/subset-ui-font.py:18 以資料夾清單掃字，未列 src/sim 時下次重建字型會漏字。CI 不跑此工具，不會立刻失敗。", "tools/subset-ui-font.py:18", "S2 把 src/Core 換成 src/sim，S3 移除 src/Classic"),
 ("行數", "S2/S3", "估計最大的新檔：catalog 228（原封）、engine 約 200、policy 181、throws 約 175、card_play 約 160。無超過 300 行。", "scripts/gen2.py 的 size 輸出", "engine 若超過 300，把測試相容轉發移到 engine 尾段並壓成單行"),
]
dump("risks.json", "risks-spec.md", ["id", "class", "phase", "risk", "where", "fix"],
     [{"id": "K%02d" % (i + 1), "class": c, "phase": p, "risk": r, "where": w, "fix": f} for i, (c, p, r, w, f) in enumerate(R)])

S = [
 ("sim/common 的建立期", "從 S3 提前到 S2。S2 的 arena 規則就需要 STEP 與 next_uint；S3 只讓經典改用它。", "arena_engine.gd:3、arena_shared.gd:68-69 在 S2 就要搬走；否則 S2 得暫放 STEP，S3 再搬第二次，違反 A7"),
 ("規則模組的次序", "規格表把 outcome 列最後，實際它只依賴 config 與 feedback，必須排在 card_play 之下。改列明確的拓撲序。", "can_use_cards（items:92）、validate_card_play（items:246）、advance_opponents（opponents:56）都呼叫 is_resolving_arena"),
 ("advance_dung_damage 的歸屬", "放 damage，不放 status。", "它呼叫 apply_health_damage（damage:49），而 damage 的 attack_damage 呼叫 has_buff（damage:61）；照規格字面放 status 會形成 status↔damage 環，腳本已驗證"),
 ("其餘歸屬補充", "clamp_fighter→geometry；random(state)→stones；_launch_item→throws；_card_fighter→card_play；redraw_stones→card_play；has_pending_dung_*→status；is_resolving_arena→outcome。", "依 core-deps.json 的呼叫邊，每項都是最低的合法位置"),
 ("ctx 參數", "只有讀到設定（直接或間接）的函式才收 ctx，115 個函式中 63 個；純函式不收。ctx 標型別 `ctx: Config`，讓解析期檢查欄位名。", "A1 寫「static func f(ctx, state, …)」；一律加 ctx 會讓 distance、has_buff 等 48 個純函式多一個無用參數"),
 ("門面數字", "圓場門面公開 19、測試相容 38，另新增 ctx；經典 11。_card_fighter 保留測試相容轉發，測試 6 處不改；engine.Policy 3 處只改第一個引數。", "規格寫介面約 22、測試約 60；以 scripts/members.py 重掃為準"),
 ("解析檢查由誰跑", "固定條款「每期結束做一次解析檢查」與 user.md「Godot 只由主 agent 串行排程，其他 agent 不得自行執行」衝突。建議 codex 不碰 Godot，解析檢查就是主控收件後的第一次 headless 匯入。", "user.md「Godot GDScript 遷移」段；佈局與分期的固定條款"),
 ("Done when 補強", "加：src/sim 下 `call(\"` 0 行；rules、opponents、classic 四個非 engine 檔 `^func ` 與 `^var ` 0 行；`git grep -n 'src/Core\\|src/Classic' -- src tests tools export_presets.cfg` 0 行；舊 .gd.uid 不存在。", "現有四條抓不到殘留的實例函式、上呼與舊路徑"),
 ("經典 units 的職責", "units 除數值表與建立外，也收 random、add_event、idle_action、find_unit、format_amount、EPSILON。不再另開檔。", "這五個函式被 engine、brain、combat 共用，units 是它們共同的最低層"),
 ("倍速表共用的影響", "sim_base.SPEEDS 用經典的 float 版本。S4 讓圓場介面改用它時，arena_view.gd:81 的 `1,2,3` 會變成 `1.0,2.0,3.0`，字串化與節點名可能改變，S4 要先核對。", "arena_view.gd:81；classic_view.gd:79 以 round(speed*100) 命名"),
 ("漏列的連動", "S2 要搬 src/Core/README.md、改 tools/subset-ui-font.py:18；S3 要搬 src/Classic/README.md。metadata.gd 直接 preload catalog，是「只經 engine」的例外，保留。", "git grep 'src/Core' 與 'src/Classic' 的結果"),
]
dump("spec-changes.json", "risks-spec.md", ["id", "topic", "proposal", "evidence"],
     [{"id": "S%02d" % (i + 1), "topic": t, "proposal": p, "evidence": e} for i, (t, p, e) in enumerate(S)])
print(len(R), len(S))
