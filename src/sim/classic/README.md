# 經典模式模擬 API

`engine.gd` 是 `RefCounted`。對局的可變狀態由呼叫端持有。

```gdscript
const ClassicBattle = preload("res://src/sim/classic/engine.gd")

var engine = ClassicBattle.new()
var state = engine.create_battle("duel", 20261029)
engine.toggle_battle(state)
state.speed = 2.0
engine.advance_battle(state, 1.0 / 60.0)
var applied = engine.use_cheat(state, "team-0-guard")
```

- `create_battle(mode, seed = 20261029)` 依 `"duel"` 或 `"melee"` 建立或重置對局。非有限 seed 回到預設值，其餘按無號 32 位元正規化。
- `toggle_battle(state)` 開始、暫停或繼續對局。
- `advance_battle(state, real_seconds)` 接收未乘倍速的真實秒數，內部使用 30 Hz 固定步進。
- `use_cheat(state, target_id)` 僅在交戰中能對存活且受傷的第 0 隊角色用藥，回傳是否成功。

## 狀態與演出

Dictionary 欄位沿用 [model.ts](../../../legacy/web/src/game/model.ts) 的 camelCase 鍵、字串種類與 ID。可選欄位缺席時以 `.get("鍵")` 讀取。`winner` 在 `"finished"` 時為隊伍編號或代表平局的 `null`。各對局有自己的 `units`、`events` 和 `projectiles`。每幀從 `state` 重新讀取陣列，結算可能替換 `projectiles`。

- `BOARD_SIZE`、`BATTLE_SPEEDS`、`TEAM_NAMES`、`ROLE_NAMES`、`CHEAT_COST` 可供介面顯示。
- 移動開始時 `unit.x/y` 已是目的格。從 `unit.action.fromX/fromY` 用 `1.0 - remaining / duration` 插值到目的格。
- 投射物用 `(state.elapsed - startedAt) / duration` 從 `fromX/fromY` 插值到 `toX/toY`。傷害由模擬在到達時結算。
- 事件 ID 遞增並保留最新 50 筆。暫停凍結時間、動作、資源與投射物。

## TypeScript 對照

<!-- wf-nav -->
- [engine.ts](../../../legacy/web/src/game/engine.ts) 對應 `engine.gd` 的 `create_battle`、`toggle_battle`、`advance_battle`、`use_cheat`。
- [rules.ts](../../../legacy/web/src/game/rules.ts) 對應 `units.gd` 的 `idle_action`、`random`、`add_event`、`create_units`。
- [combat.ts](../../../legacy/web/src/game/combat.ts) 對應 `brain.gd` 的 `choose_action`、`finish_action`。
- [attacks.ts](../../../legacy/web/src/game/attacks.ts) 對應 `combat.gd` 的 `roll_damage`、`apply_damage`、`launch_projectile`、`advance_projectiles`。
- [pathfinding.ts](../../../legacy/web/src/game/pathfinding.ts) 對應 `grid.gd` 的 `distance`、`has_line_of_sight`、`can_reach_target`、`next_step`。格位沿用 `{"x": x, "y": y}`，無路徑時回傳 `null`。
