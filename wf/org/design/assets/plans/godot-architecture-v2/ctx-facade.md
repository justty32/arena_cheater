# ctx 與 engine 門面

[入口](README.md)｜成員表 [facade.json](facade.json)（69 列）｜函式歸屬 [core-functions.json](core-functions.json)

## config.gd（ctx）

`src/sim/arena/config.gd`，`extends RefCounted`，載入後唯讀。欄位沿用 `arena_shared.gd:8-15` 的 8 個，名稱與型別不變：`balance`、`cards`、`arena_radius`、`spike_pit_radius`、`throw_target_radius`、`throw_origin`、`throw_profiles`、`redraw_cooldown`。

config 本身只放三樣東西：

- 常數 `Catalog`（preload catalog）與 `DEFAULT_PATH`，值沿用 S1 之後 `arena_shared.gd:4` 的路徑。
- `func _init(source: String = DEFAULT_PATH)`，內容逐行搬自 `arena_shared.gd:17-36`，含「傳 JSON 文字或傳路徑」的判斷與兩個 `push_error`。
- `static func load_balance(table) -> Dictionary`，內容逐行搬自 :38-66。它不讀任何實例欄位，改 static 不改行為。

其餘常數歸各自的規則模組，engine 轉發測試要用的：

| 常數 | 去處 | engine 是否轉發 |
|---|---|---|
| `COLORS` | `rules/stones.gd` | 是，`const COLORS = Stones.COLORS` |
| `DUNG_TICK_EPSILON` | `rules/status.gd` | 否 |
| `JS_EPSILON` | `rules/feedback.gd` | 否 |
| `TRAP_CLOCK_EPSILON` | `rules/traps.gd` | 否 |
| `STEP` | `common/sim_base.gd` | 是，`const STEP = SimBase.STEP` |
| `SPECIES` | `setup.gd` | 否 |
| `INTERVAL` | `opponents/roster.gd` | 否 |
| `RESOURCES`、`WORLD` | `opponents/turn.gd` | 否 |
| `Policy` | `opponents/turn.gd` preload | 是，engine 另寫同名 preload |

**規則模組的 ctx 參數。** 只有直接或間接讀到上面 8 個欄位的函式才收 ctx，放第一個參數，標型別 `ctx: Config`。115 個函式中有 63 個要收 ctx，48 個是純函式，例如 `distance`、`has_buff`、`draw_stones`、`format_hp`，簽名不加 ctx。每個函式要不要收 ctx，看 core-functions.json 的 `needs_ctx` 欄。

## 建構方式

現在有兩種用法，都保留：

- 傳路徑或不傳：`Core.new()`、`Arena.new()` 用預設路徑，測試 6 處（opponent_cases:4、opponent_evaluation:15、opponent_strategy_cases:25、run.gd:34、field_controls_cases:8、hand_pages_cases:28）。
- 傳 JSON 文字：`arena_view.gd:55` 的 `EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH))`。

engine 寫成：

```gdscript
extends RefCounted
const Config = preload("res://src/sim/arena/config.gd")
var ctx: Config
func _init(source: String = Config.DEFAULT_PATH) -> void:
	ctx = Config.new(source)
```

如果 `Config.DEFAULT_PATH` 不能當預設值而解析失敗，改寫字面路徑，並在兩處加註要同步。不可改成空字串代表預設，因為 `new("")` 現在會走 push_error。

## engine 門面

engine 是唯一的實例，介面與測試照舊 `new()`。它只做四件事：持有 ctx、實作 `toggle_arena`／`advance_arena`／`_step`、轉發，以及保留三個常數。

| 段 | 成員數 | 內容 |
|---|---|---|
| 公開 API | 19 | 介面在用的成員。15 個方法：`create_arena`、`toggle_arena`、`advance_arena`、`play_card`、`validate_card_play`、`choose_deliberation`、`redraw_stones`、`configure_match`、`find_payment`、`payment_status`、`can_use_cards`、`is_resolving_arena`、`known_upcoming_cards`、`area_spell_targets`、`preview_throw_contact`。4 個屬性：`balance`、`cards`、`throw_origin`、`throw_profiles` |
| 公開 API（新增） | 1 | `ctx`，給測試改呼 Policy 時用 |
| 測試相容轉發 | 38 | 只有測試在用的成員：30 個方法、3 個屬性（`arena_radius`、`spike_pit_radius`、`throw_target_radius`）、3 個常數（`COLORS`、`STEP`、`Policy`）、`load_balance`，加上 `_card_fighter` |
| 經典公開 API | 11 | 見 [classic](classic.md) |

清點方法：`scripts/members.py` 掃 `src/Godot`、`tests/GodotCore`、`tests/GodotUI`、`tests/parity`，不限接收者的變數名。實際接收者有 `engine`、`core`、`arena`、`_engine`、`hand.engine`、`_view.engine`、`EngineScript`、`Rules`。再與蒐集線的 `tests-fragile.json` 交叉核對：指向 src/Core、src/Classic 的列（index 11-17、22、44-49）都在掃描結果內。掃描中有幾個同名但接收者不是 engine，已排除：`arena.*`（view）、`DEFAULTS.cards`、`items.cards`、`view.toggle_battle`、`Text.COLORS`。

**屬性轉發**一律用 getter，例如 `var balance: Dictionary: get: return ctx.balance`。這樣同一份資料只有一個來源。已確認測試與介面沒有對這 8 個欄位整體賦值；`engine.balance` 只被讀取或做深比較，例如 `metadata.gd:67`、`data.gd:16`。

**方法轉發**一律逐字複製原簽名首行，保留預設值，函式體只有一行。`-> void` 的方法不寫 `return`。facade.json 的 `impl` 欄有每一列的寫法。

## NPC session 在 static 模組下的寫法

`opponents/turn.gd` 的 `_opponent_turn(ctx, state, actor, ally)` 逐行對應 `arena_opponents.gd:64-96`，只換掉 `self` 與實例呼叫：

```gdscript
var session = actor.duplicate(true)
for key in WORLD:
	session[key] = state[key]
var decision = Policy.plan(ctx, session, ally, true)
...
if not CardPlay.redraw_stones(ctx, session, exchange.handId, exchange.stones):
...
if not CardPlay.play_card(ctx, session, play.handId, play.target, play.payment):
...
	var choice = Policy.choose_offer(ctx, session, ally, offer.candidates)
	CardPlay.choose_deliberation(session, offer, choice)
if ctx.cards[play.cardId].target == "ground":
...
Feedback.arena_log(state, message)
```

做法不變：session 是 actor 的深拷貝，掛上 WORLD 9 鍵的參考，用同一套規則函式操作 session，最後把 RESOURCES 9 鍵寫回 actor，並同步 `state.nextId`。`advance_opponents(ctx, state)` 同樣只把 `_card_fighter` 換成 `CardPlay.card_fighter`。

session 沒有 `opponents` 鍵，`supportedId` 是 actor 的支持者。`apply_health_damage` 在 session 上的行為就靠這兩點，不要改。
