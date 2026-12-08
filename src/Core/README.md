# 圓場 GDScript 核心契約

```gdscript
const ArenaEngine = preload("res://src/Core/arena_engine.gd")
var engine = ArenaEngine.new()
var state = engine.create_arena(73021)
engine.toggle_arena(state)
engine.advance_arena(state, elapsed_seconds)
```

建構時預設載入 res://src/arena/data/arena-balance.json。可傳入 JSON 文字或檔案路徑。engine.balance 是以 TS balance-schema 別名查值的 Dictionary。engine.cards 是以 cardId 查卡面資料的 Dictionary，迭代順序為原始牌表順序。

所有狀態、卡面、點與回傳物件逐鍵沿用 src/arena/shared/types.ts 與 src/arena/items 的 camelCase 字典。完整欄位如下，? 表示鍵可省略，用 get 存取。物件 id 為 int，鬥士 id、卡牌種類、姿勢、事件與結果理由為原字串。座標是兩個 float 欄位 x/y。

```
ArenaState: seed time accumulator status speed pendingDeliberation? knownUpcomingCount fighters latestThrow? items traps arrows effects logs hand stones randomState deck discard redrawAvailableAt supportedId winnerId? resultReason? nextId supportKillRewardStones
Fighter: id name species color x y facing hp maxHp stamina maxStamina baseMaxStamina radius speed attack weapon shield pose poseUntil lastAttack lastMoved nextAttack targetId? ammo durability parryUntil nextParry knockback? rootedUntil? dungDamage? buffs
Knockback: fromX fromY toX toY start until
DungDamage: nextTickAt until
Buff: kind until
GroundTrap: kind id x y armedAt expiresAt
ThrownItem: id weapon x y fromX fromY toX toY launched landsAt landed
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
