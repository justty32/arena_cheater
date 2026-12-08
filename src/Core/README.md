# 圓場 GDScript 核心契約

```gdscript
const ArenaEngine = preload("res://src/Core/arena_engine.gd")
var engine = ArenaEngine.new()
var state = engine.create_arena(73021)
engine.toggle_arena(state)
engine.advance_arena(state, elapsed_seconds)
```

建構時預設載入 res://data/arena-balance.json。可傳入 JSON 文字或檔案路徑。engine.balance 是以 TS balance-schema 別名查值的 Dictionary。engine.cards 是以 cardId 查卡面資料的 Dictionary，迭代順序為原始牌表順序。

### 場邊對手

`create_arena(seed)` 起始有七名鬥士及零名場邊對手。UI 準備頁預設三名對手，可用獨立預覽狀態呼叫 `configure_match(state, {"supportedId": "fighter-0", "opponentCount": 3, "difficulty": "normal"})`。同 seed、同設定得到相同支持者、對手次序與起手資源。只接受 ready 狀態及完整三欄。對手數為 0–6 整數，難度接受 easy、normal、hard。失敗回 false 且保留原狀。重試時將 `match_options(state)` 傳給同 seed 的新局。

`state.opponents` 的每個 actor 含 `id, name, supportedId, hand, stones, deck, discard, randomState, knownUpcomingCount, redrawAvailableAt, supportKillRewardStones, nextActionAt, lastAction`。手牌與石的格式同玩家。可選的 `latestThrow` 使用相同投送回饋格式。`lastAction` 初值為空字典；行動後含 `kind`（cast 或 redraw）、`cardId, time, target, text`。世界物件以單一遞增 nextId 配號。讀取玩家預覽與對手投送回饋時，分別使用各自的 latestThrow。

三個難度共用決策與支付規則，決策間隔依序為 6、4、2 秒遊戲時間。固定步進先處理鬥士與陷阱，再按對手次序決策，每名存活支持者的巫師每次到期最多施法或換石一次。落地與拾取依施法者及世界物件 ID 回寫。支持者死亡停止後續決策，已發射的箭仍按原鬥士歸屬結算擊殺獎勵。

可用 `advance_opponents(state)` 驗證單次到期決策。施法與換石成功時才更新 `lastAction`。到期後等待只推進該對手的 `nextActionAt`；暫停、玩家待選牌、支持者死亡或正在結算時，該對手的決策時鐘也保持原值。整局重播使用 `advance_arena(state, elapsed_seconds)`。

#### 對手策略檔案導航

- [arena_opponents.gd](arena_opponents.gd) 負責組局、排程、隔離各施法者資源，以及透過共用核心提交施法、換石與選牌。
- [arena_opponent_policy.gd](arena_opponent_policy.gd) 負責為手牌與謹慎思考候選挑選行動及目標。

每次到期決策與謹慎思考的候選評估共用以下策略。評估只讀取場內公開狀態、自身手牌與石，以及合法揭示的牌。

- [arena_opponent_tactics.gd](arena_opponent_tactics.gd) 讀取公開戰況，估算迫近攻擊、可生效的傷害與治療，以及控制和持傷延長後的收益。
- [arena_opponent_geometry.gd](arena_opponent_geometry.gd) 產生有限的範圍圓心，依飛行或武裝延遲估計短距移動，檢查投送首撞與在途物件交會。命中與拾取仍由核心物理結算。
- [arena_opponent_resources.gd](arena_opponent_resources.gd) 依指定色、其他手牌與已揭示的下一張牌挑選付款石，並依保留價值選擇換石時的棄牌與石。規劃過程不推進 RNG。

所有狀態、卡面、點與回傳物件逐鍵沿用 legacy/web/src/arena/shared/types.ts 與 legacy/web/src/arena/items 的 camelCase 字典。完整欄位如下，? 表示鍵可省略，用 get 存取。物件 id 為 int，鬥士 id、卡牌種類、姿勢、事件與結果理由為原字串。座標是兩個 float 欄位 x/y。

```
ArenaState: seed time accumulator status speed pendingDeliberation? knownUpcomingCount fighters latestThrow? items traps arrows effects logs hand stones randomState deck discard redrawAvailableAt supportedId winnerId? resultReason? nextId supportKillRewardStones opponents? difficulty? opponentOpeningId?
Fighter: id name species color x y facing hp maxHp stamina maxStamina baseMaxStamina radius speed attack weapon shield pose poseUntil lastAttack lastMoved nextAttack targetId? ammo durability parryUntil nextParry knockback? rootedUntil? dungDamage? buffs
Knockback: fromX fromY toX toY start until
DungDamage: nextTickAt until
Buff: kind until
GroundTrap: kind id x y armedAt expiresAt
ThrownItem: id weapon x y fromX fromY toX toY launched landsAt landed casterId?
ThrowFeedback: itemId handCardId itemKind launchedAt impact? pickup?
ThrowImpact: at x y reason fighterId? damage? dungApplied? otherItemId?
Pickup: at fighterId
Arrow: id ownerId x y vx vy damage expiresAt
ArenaEffect: id x y text color at kind itemKind? areaRadius? cardId?
DeliberationOffer: candidates resumeOnChoice
MagicStone: id color
HandCard: id cardId
Card: id name subtitle description cost target throwRange? areaRadius? damage? color icon
StoneCost: generic colored
CardTarget: fighterId? x? y?
PaymentStatus: valid selectedCount requiredCount missingColors missingGeneric excessCount invalidSelection
CardPlayValidation: ok reason?
```

方法參數與回傳沿用原 TS 順序，函數名稱用 snake_case。find_payment(state, cost) 回傳 Array 或 null。payment_status、can_pay_cost 接受 (state, cost, stone_ids)。validate_card_play、play_card 接受 (state, hand_card_id, target, stone_ids)，分別回傳驗證字典與 bool。redraw_stones(state, hand_card_id, stone_ids) 回傳 bool。choose_deliberation(state, offer, index) 接受原 offer 字典。known_upcoming_cards(state) 回傳 Array。preview_throw_contact(card, aim, fighters) 回傳 Fighter 或 null。自行設定 state.supportedId 與 state.speed。所有命令就地修改狀態。
