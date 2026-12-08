# 依賴無環驗證（S2 圓場核心）

[入口](README.md)｜邊表 [core-deps.json](core-deps.json)（89 條）｜函式表 [core-functions.json](core-functions.json)

**結論：照本計畫的歸屬沒有環。** 照規格字面把 `advance_dung_damage` 放進 status 會形成 status↔damage 環，解法是把它放進 damage。

## 怎麼推的

`scripts/gen.py` 讀 HEAD 的 `src/Core` 原始碼，對每個函式體去掉字串與註解後，抽出它呼叫的函式、讀到的實例欄位與常數。`call("can_equip")` 這種字串呼叫另外補記。再依對照表把每個名字對到新模組，跨模組的引用就是一條依賴邊。engine 對外轉發的成員也算邊。最後用 Kahn 演算法排序，殘餘節點就是環。

讀到 8 個設定欄位（`balance` 等）算依賴 config。函式名當 Callable 傳遞（`any(has_pending_dung_tick)`）也算呼叫。catalog 的 `build_cards` 裡的 `balance` 是參數，已排除。

## 拓撲序（由低到高）

```text
common/sim_base
catalog → config
rules: feedback → geometry → stones → equipment → status → outcome
       → deck → damage → combat → traps → throws → card_play
setup
opponents: resources → tactics → candidates → policy → roster → turn
engine
```

每條邊的終點都排在起點之前，已用腳本逐條核對。分層規則也成立：rules 沒有一條邊指向 opponents 或 engine，opponents 沒有一條邊指向 engine。7 層鏈的函式、常數、變數名沒有重複，所以沒有同名覆寫，改 static 不改變呼叫解析。

各模組直接依賴的對象如下。每個 rules 與 opponents 模組另外都依賴 config：要用 ctx 的直接讀欄位，其餘只作型別標註。

| 模組 | 依賴 |
|---|---|
| feedback、equipment、geometry | 無 |
| stones | sim_base |
| status | geometry |
| outcome | feedback |
| deck | stones |
| damage | status、geometry、feedback、stones |
| combat | damage、status、geometry、equipment、feedback |
| traps | damage、geometry、feedback |
| throws | damage、status、equipment、geometry、feedback |
| card_play | outcome、deck、stones、geometry、damage、feedback、traps、throws |
| setup | stones、deck |
| resources | stones、deck |
| tactics | damage、equipment、geometry、feedback、sim_base |
| candidates | geometry、status、throws、card_play |
| policy | resources、tactics、candidates、geometry、equipment、damage、card_play |
| roster | deck |
| turn | roster、policy、outcome、card_play、feedback |

## 指定檢查的六處

**1. `arena_combat.gd:103` 的 `call("can_equip")`。** 改成 `Equipment.can_equip(fighter, item.weapon)`。equipment 只依賴 config，排在 combat 之下，所以這條上呼變成一般的往下依賴。原本 `call` 對 self 呼叫，參數與回傳相同，行為不變。

**2. `arena_damage.gd:147-155` 對 `state.opponents` 的處理。** 留在 `damage.apply_health_damage`。它只把 actor 當普通 Dictionary 讀寫，呼叫 `Stones.draw_stones(actor, …)`，完全不呼叫 opponents 模組，所以不產生 rules→opponents 的邊。nextId 交接的三行（150-152）照原次序保留。`arena_throws.gd:32-40` 的 `_throw_record` 也是同樣的資料層跨層，留在 throws。

**3. `play_card` 與 traps、throws。** 單向：card_play 呼叫 `Traps.place_trap` 與 `Throws.launch_item`，traps 與 throws 都不回呼 card_play。`_launch_item` 放進 throws，因為它建立的飛行物與 `latestThrow` 紀錄，之後由 throws 的 `_land_item`、`_try_pickup` 回寫。

**4. `redraw_stones`。** 放 card_play。它需要 `can_use_cards`（card_play）、`hand_card_index` 與 `consume_card`、`draw_card`（deck）、`draw_stones`（stones），能同時看到這些模組的最低位置就是 card_play。放 stones 會造成 stones→deck→stones 的環。

**5. `is_resolving_arena` 與 `has_pending_dung_*`。** `is_resolving_arena` 放 outcome。它只讀 `ctx.balance.matchDuration` 與 state，outcome 因此只依賴 config 與 feedback，排得很低，card_play、turn、engine 都能往下呼叫。`has_pending_dung_tick`／`has_pending_dung_damage` 放 status，只有 engine 的 `_step` 用。

**6. `_step` 的呼叫順序。** 留在 engine，逐行對應如下，順序不變：

```text
started_at = state.time; state.time += STEP
Throws.advance_items(ctx, state, STEP)
Combat.advance_arrows(ctx, state, STEP)
Damage.advance_dung_damage(ctx, state)
may_act = not Outcome.is_resolving_arena(ctx, state)
positions = Traps.trap_movement_start(state, started_at)（may_act 且有陷阱時）
每名鬥士：may_act → Combat.act(ctx, state, f, STEP)
          否則 → Status.sync_stamina(ctx, f, state.time)、Status.advance_control(ctx, state, f)、attack 改 idle
Combat.separate_fighters(ctx, state)
Traps.advance_traps(ctx, state, started_at, positions)（may_act 且有陷阱時）
Turn.advance_opponents(ctx, state)（有 opponents 時）
effects 過濾 → alive → 清陷阱 → 時限判斷
Status.has_pending_dung_damage(state) → Outcome.finish(state, alive)
```

## 反例：照規格字面會出現的環

規格表把「糞便持傷」列在 status。`advance_dung_damage` 每次 tick 都呼叫 `apply_health_damage`（damage:49），而 damage 的 `attack_damage` 呼叫 `has_buff`（damage:61），`damage_fighter` 也用 status 的常數。結果 status→damage→status 成環，腳本的反例檢查也回報此環。

**最小解法：** `advance_dung_damage` 改放 damage。status 只保留「上狀態」的 `apply_dung_status` 與查詢，damage 負責「結算持傷」。改動只牽涉這一個函式，不需要新模組。

## 其餘為了無環而決定的歸屬

- `clamp_fighter` 放 geometry：status（advance_control）、damage（launch_fighter）、combat（separate_fighters）三者都用。
- `random(state)` 放 stones：stones、deck、setup、roster 都需要它，其中最低的是 stones。
- `_card_fighter` 改名 `card_fighter`，放 card_play。turn 與 candidates 都排在 card_play 之上。
- `_position_at` 改名 `position_at`，留 throws。candidates 依賴 throws。
