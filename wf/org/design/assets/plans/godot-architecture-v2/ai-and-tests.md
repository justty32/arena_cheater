# 對手 AI 改寫面與測試改動

[入口](README.md)｜逐種對照 [ai-rewrite.json](ai-rewrite.json)（20 種成員＋簽名 1 列）

## AI 四檔的 98 處 `engine.*`

四檔共 27 個 static 函式，首參 `engine` 一律改名 `ctx`，型別標 `Config`。98 處引用依成員種類改寫如下，每種的次數與目標寫法見 json：

- **ctx 欄位**，62 處：`balance` 47、`throw_profiles` 5、`cards` 5、`throw_origin` 3、`spike_pit_radius` 2。寫法是把 `engine.` 換成 `ctx.`。
- **規則函式**，30 處。`distance` 13、`swept_circle_time` 3 改呼 `Geometry`，不收 ctx。`can_equip` 3 改呼 `Equipment`，不收 ctx。`attack_damage` 3 改呼 `Damage.attack_damage(ctx, …)`。`is_throwable_target` 2、`is_trap_target` 1、`area_spell_targets` 1 改呼 `Geometry`，要補 ctx。其餘 4 種各 1 處：`validate_card_play` 改呼 `CardPlay`，要補 ctx；`known_upcoming_cards` 改呼 `Deck`、`hundredths` 改呼 `Feedback`、`has_buff` 改呼 `Status`，都不收 ctx。
- **常數**，3 處：`STEP` 2 改用 `SimBase.STEP`，`COLORS` 1 改用 `Stones.COLORS`。
- **私有改公開**，3 處：`_position_at` 2 改用 `Throws.position_at`，`_card_fighter` 1 改用 `CardPlay.card_fighter`。

四檔之間互呼的寫法：policy 現在的 `const Geometry = preload("arena_opponent_geometry.gd")` 改成 `const Candidates = preload("res://src/sim/arena/opponents/candidates.gd")`。`Geometry` 這個名字留給 `rules/geometry.gd`。三個 preload 都改用絕對路徑。

**撞名，要先處理。** `policy._options(engine, state, ally, card, ctx: Dictionary)` 的最後一個參數已經叫 `ctx`，是 tactics 的評估字典，函式體內用到 12 處，包括 `ctx.inFlight`、`ctx.enemies`、`ctx.attacks`，以及傳給 tactics 的引數。要先把它改名 `context`（tactics 本來就用這個名字），再把 `engine` 改名 `ctx`。

**lambda。** 對手模組裡有三個 lambda。`policy:119` 的 lambda 改為捕捉參數 ctx：`func(t): return Geometry.distance(t, aim) < ctx.spike_pit_radius`。`resources:58` 與 `tactics:64` 的排序 lambda 不碰 engine，不改。

**完成條件。** `git grep -n 'engine' -- src/sim/arena/opponents` 回傳 0 行。檢查字串不帶點，連參數名也要清掉，比規格的 `engine\.` 更嚴。

## 對手模組的切法

| 新檔 | 來源 |
|---|---|
| `opponents/roster.gd` | `arena_opponents.gd` 的 `INTERVAL`、`match_options`、`configure_match` |
| `opponents/turn.gd` | `RESOURCES`、`WORLD`、`advance_opponents`、`_opponent_turn`，並 preload policy |
| `opponents/policy.gd` | `arena_opponent_policy.gd` 整檔 |
| `opponents/tactics.gd` | `arena_opponent_tactics.gd` 整檔 |
| `opponents/candidates.gd` | `arena_opponent_geometry.gd` 整檔，改名 |
| `opponents/resources.gd` | `arena_opponent_resources.gd` 整檔 |

turn 是唯一會提交動作的檔：它呼叫 `play_card`、`redraw_stones`、`choose_deliberation`，並把結果寫回 actor。其餘四個策略檔只做唯讀規劃。

## 測試的改動（S2）

只改因搬檔而斷的地方，不新增測試。以下行號以 HEAD `3b5aac8` 為準；S1 若動到同一檔，以 grep 結果為準。

**preload 路徑改成 `res://src/sim/arena/engine.gd`，共 6 處：**

- `tests/GodotCore/run.gd:3`
- `tests/GodotCore/opponent_cases.gd:3`
- `tests/GodotCore/opponent_evaluation.gd:4`（不在 CI，但同批改）
- `tests/GodotCore/opponent_strategy_cases.gd:3`
- `tests/GodotUI/field_controls_cases.gd:3`
- `tests/GodotUI/hand_pages_cases.gd:4`

**metadata 兩處：**

- `tests/GodotCore/metadata.gd:3` 的 Catalog preload 改成 `res://src/sim/arena/catalog.gd`。
- `tests/GodotCore/metadata.gd:37` 的字串 `res://src/Core/arena_shared.gd` 改成 `res://src/sim/arena/config.gd`。

**`engine.Policy` 共 3 處：** `opponent_cases.gd:261`、`opponent_cases.gd:264`、`opponent_strategy_replay.gd:45`。把第一個引數 `engine` 改成 `engine.ctx`，其餘不動。原因是新 policy 的首參型別是 Config，傳 engine 會在執行期出錯。`engine.Policy` 本身由 engine 的同名 preload 常數保留。

**`engine._card_fighter` 共 6 處，測試不改。** 這 6 處是 `opponent_cases.gd:89,117,180,249,276,278`。engine 保留 `_card_fighter` 測試相容轉發，轉到 `CardPlay.card_fighter`。之後測試要改動時，再改呼公開名 `card_fighter`；本輪不收。

**其餘核心測試不改。** 它們只用 engine 成員，facade.json 已逐名保留。
