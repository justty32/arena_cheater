# GDScript 第 A 批（src/Core 12 檔、src/Classic 1 檔）觀察

逐檔卡在 [gd-cards-core.json](gd-cards-core.json)（13 列）。以下只寫跨檔事實，出處為 `檔:行`。

## 繼承與引用結構

- 繼承鏈以路徑字串 extends：`arena_engine`(1)→`arena_opponents`→`arena_throws`→`arena_items`→`arena_combat`→`arena_damage`→`arena_shared`(RefCounted)。各檔 line 1 為 extends。
- `arena_shared.gd:3` preload `arena_catalog.gd`；`arena_opponents.gd:3` preload `arena_opponent_policy.gd`；policy:3-5 以相對路徑 preload resources／geometry／tactics。
- Policy／Tactics／Geometry／Resources 皆 `extends RefCounted`、全 static，首參 `engine` 無型別；呼叫引擎的私有函式：geometry:12 `_card_fighter`、geometry:72 `_position_at`。tests 也直接呼叫 `engine._card_fighter`（opponent_cases.gd:89 等）與 `engine.Policy`（:261）。
- `arena_combat.gd:103` 以 `call("can_equip", ...)` 呼叫定義在下游 `arena_items.gd:10` 的方法。
- 13 檔皆無 `class_name`、無 signal、無 `:=`（`git grep` 無命中）。
- `src/Classic/battle_engine.gd` 不引用任何 Core 檔，僅被 `src/Godot/Classic/*`（classic_view:5、classic_display:3、classic_board:5）與 `tests/GodotCore/run.gd:4` preload。
- 圓場引擎入口 `arena_engine.gd` 被 `src/Godot/arena_view.gd:5,55`、`Pregame/arena_match_setup.gd:70,75`、6 個 tests runner（見卡 used_by）使用。`project.godot`、`scenes/` 無任何 `src/Core`／`src/Classic` 引用（git grep 無結果）。`export_presets.cfg:8,23` include_filter 含 `src/Core/*.gd`、`src/Classic/*.gd`。

## 圓場 state 頂層鍵與寫入者

建立：`arena_engine.gd:38-43`（`create_arena`）。其餘寫入：

| 鍵 | 寫入處 |
|---|---|
| seed | engine:38 |
| time／accumulator | engine:38,63,54-59 |
| status | engine:38,49,95；items:184,201（謹慎思考暫停／恢復） |
| speed | engine:38（僅初值 1.0；本批無其他寫入） |
| fighters | engine:31-38 建立；欄位由 combat／damage／items／throws 修改 |
| items | items:337（append）；throws:136（重建陣列）、:43-47（欄位）；opponents:89（casterId） |
| traps | items:355、:417；engine:85 |
| arrows | combat:8、:38 |
| effects | damage:9；items:316；throws:55；engine:82 |
| logs | damage:4（arena_log）；engine:40 |
| hand／deck／discard | items:51,41,47,170,183,198 等 |
| stones | shared:77（draw_stones）；items:165 |
| randomState | shared:72；engine:41 |
| redrawAvailableAt | items:224；engine:42 |
| knownUpcomingCount | items:42,46,69；engine:42 |
| supportedId | engine:42；opponents:47 |
| supportKillRewardStones | damage:145,153；engine:43 |
| nextId | shared:78；damage:10,150,152；combat:11；items:52,321,336,359；throws:57；opponents:44,93；engine:43 |
| pendingDeliberation | items:184,199,207 |
| latestThrow | items:344；throws:51（.impact）、:153（.pickup） |
| opponents／difficulty／opponentOpeningId | opponents:43-46 |
| winnerId／resultReason | engine:104,105,109,110 |

對手 actor 字典（opponents.gd:35-39）另有 id、name、supportedId、nextActionAt、lastAction、randomState、hand、stones、deck、discard、knownUpcomingCount、supportKillRewardStones、redrawAvailableAt、nextId；`_opponent_turn` 以 `actor.duplicate(true)` 為 session，WORLD(:7) 鍵以參考掛入，RESOURCES(:5) 鍵寫回(:90-92)。

Classic state（battle_engine.gd:45-50）鍵：mode status speed elapsed accumulator seed rng units events nextEventId projectiles nextProjectileId winner influence maxInfluence cheatCount，與圓場鍵集合僅 status／speed／accumulator／seed 同名。

## 跨檔重複的函式、常數、模式

- 固定步長：`STEP = 1.0 / 30.0` 於 engine:3 與 battle_engine.gd:8。
- LCG（1664525、1013904223、`& 0xffffffff`、`/ 4294967296.0`）：shared:68-73 與 battle_engine.gd:139-141；Classic 的 `random` 與 Core 的 `random` 同名各自實作。
- seed 轉 uint32（`int(fmod(x, 4294967296.0)) & 0xffffffff`）：engine:15-16、opponents:27、battle_engine.gd:44。
- Fisher-Yates：engine:19-23（入場洗位）、items:29-34（`_shuffle_cards`）。
- 1e-9 字面值：shared:6（DUNG_TICK_EPSILON）、shared:134、items:3（TRAP_CLOCK_EPSILON）、engine:55、opponents:54、battle_engine.gd:18（EPSILON）。
- 攻擊距離公式（`bowCenterReach` 或 半徑和＋`<weapon>StartGap`）：combat:113、tactics:9-10,16-17,127-128、geometry:18-19。
- 體力消耗 `balance.get(weapon + "StaminaCost", attackStamina)`：combat:115、tactics:18。
- 「最近存活鬥士」迴圈：combat:80-87、tactics:24-34。
- 付款石選擇兩套：items:95 `find_payment` 與 resources:52 `payment`（最終由 `validate_card_play` 驗證，policy:64）。
- 姿態清單 `["airborne","fallen","rising"]`（damage:83、items 等、policy:138、tactics:12,123）散見多檔。
- 以字串組出 balance 鍵：`balance[weapon + "HitGap"/"StartGap"/"Windup"/"Cooldown"/"Bonus"]`、`balance[kind + "Hp"]` 等（combat:53,113,120-121；damage:58；engine:28-33；shared:35-36）。
- 硬編 card id／buff kind／trap kind（逐處）：items:266 `growth`、:294 `deliberate`、:301-307 match 內 `lightning`／`bloodlust`／`growth`、:305-306 buff `bloodlust`、:329 `intuition`、:360 與 :421 `bear-trap`；policy:78 `intuition`、:81 `growth`、:86 `bloodlust`；tactics:121 buff `bloodlust`、:139 `spike-pit`、:154 `dung`；throws:52,56 `pot`、:107 `dung`；damage:65 buff `bloodlust`；shared:34 投擲種類清單（含 `pot`、`dung`）。

## 讀 JSON／資料檔

- 僅 `arena_shared.gd:4,17-24` 處理 balance：預設路徑 `res://src/arena/data/arena-balance.json`，`_init(source)` 接 JSON 字串或路徑；`arena_view.gd:55` 傳入字串。驗證 schema_version 2、columns `["id","value","unit"]`(:39-41)。
- `arena_catalog.gd:4-206` 的 SCHEMA（201 筆）與 :210-227 的 18 張卡字面值為程式內表；`tests/GodotCore/metadata.gd:58` 比對 SCHEMA 與 TypeScript schema。
- Classic 與其他 Core 檔不讀任何檔案。`tools/subset-ui-font.py:18` 會掃 `src/Core`、`src/Classic` 目錄的文字。

## 行數最大檔區段（> 300 行）

- `arena_items.gd`（430）：裝備 6-27；牌庫／手牌 29-89；付款 91-148；手牌索引與消耗、謹慎思考、換石 151-225；`validate_card_play` 228-287；`play_card`／`_launch_item` 290-350；陷阱 353-430。
- `battle_engine.gd`（371）：常數表 1-38；公開 API 41-92；結束與單步 95-132；RNG／事件 135-151；單位 154-178；行動 AI 181-240；傷害與投射物 243-314；距離、視線、BFS 317-371。
- 次大：`arena_catalog.gd`（228，SCHEMA 4-206 占約 88%）；`arena_damage.gd`（185）；`arena_opponent_policy.gd`（181）。
- `arena_combat.gd` 的 `act`（63-130）為單一約 68 行函式。

## 缺證據項

- `src/Godot` 內經 engine 實例呼叫的方法清單只列至 `engine.` 前綴搜尋所見，未追蹤別名變數（如 `core.`、`arena.`）在 tests 的完整呼叫面。
- `speed` 在 UI 端是否被寫入，本批未查（src/Godot 不在範圍）。
