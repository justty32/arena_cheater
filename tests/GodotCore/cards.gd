extends RefCounted

var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [catalog_and_exact_payment, payment_rejection_reasons, card_command_phases,
		lightning_and_growth, bloodlust_refresh, intuition_draw_order, deliberation_transaction,
		empty_offers_and_recycling, redraw_clock, bear_trap_transaction]

func _ready_card(card_id: String, colors: Array = ["red", "blue", "green"]) -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	_deal(state, card_id, colors)
	return state

func _deal(state: Dictionary, card_id: String, colors: Array) -> void:
	state.hand = [{"id": state.nextId, "cardId": card_id}]
	state.nextId += 1
	state.stones = []
	for color in colors:
		state.stones.append({"id": state.nextId, "color": color})
		state.nextId += 1

func _cast(state: Dictionary) -> bool:
	var card: Dictionary = state.hand[0]
	var ids = engine.find_payment(state, engine.cards[card.cardId].cost)
	return engine.play_card(state, card.id, {"fighterId": state.fighters[0].id, "x": 0, "y": 0}, [] if ids == null else ids)

func _reject(state: Dictionary, target: Dictionary, ids: Array, label: String) -> void:
	var before: Dictionary = state.duplicate(true)
	test.check(not engine.play_card(state, state.hand[0].id, target, ids), label)
	test.equal(state, before, label + " leaves all state unchanged")

func catalog_and_exact_payment() -> bool:
	# The original arena-balance.test.ts catalog contract.
	var catalog = [
		["lightning-rain", 0, {"red": 1}], ["divine-wrath", 0, {"red": 4}], ["stone", 1, {}],
		["pot", 2, {}], ["dung", 0, {"black": 1}], ["spike-pit", 2, {}], ["bear-trap", 2, {}],
		["sword", 2, {}], ["spear", 1, {}], ["hatchet", 2, {"yellow": 1}], ["club", 2, {}],
		["shield", 3, {}], ["bow", 1, {}], ["lightning", 0, {"red": 1}],
		["bloodlust", 1, {"red": 1}], ["deliberate", 0, {"blue": 1}],
		["intuition", 0, {"blue": 1}], ["growth", 2, {"green": 1}],
	]
	test.equal(engine.cards.keys(), catalog.map(func(row): return row[0]), "card order")
	var colors = ["yellow", "blue", "green", "black", "red"]
	for row in catalog:
		var id: String = row[0]
		var state: Dictionary = _ready_card(id, colors + colors + colors + colors)
		var cost: Dictionary = engine.cards[id].cost
		test.equal(cost, {"generic": row[1], "colored": row[2]}, id + " approved cost")
		var payment = engine.find_payment(state, cost)
		if not payment is Array:
			test.check(false, id + " must be affordable")
			continue
		var target: Dictionary
		match engine.cards[id].target:
			"self":
				target = {}
			"fighter":
				target = {"fighterId": state.fighters[0].id}
			"ground":
				target = {"x": 0.0, "y": engine.throw_target_radius}
			_:
				target = {"x": 0.0, "y": 0.0}
		state.fighters[0].x = 0.0
		state.fighters[0].y = 0.0
		state.fighters[0].hp -= 5
		_reject(state, target, payment.slice(1), id + " short payment")
		_reject(state, target, payment + [payment[0]], id + " excess duplicate")
		_reject(state, target, payment.slice(1) + [99999], id + " nonexistent stone")
		var unused: Array = state.stones.filter(func(stone): return stone.id not in payment)
		_reject(state, target, payment + [unused[0].id], id + " excess distinct")
		if not row[2].is_empty():
			var wrong: Array = state.stones.filter(func(stone): return not row[2].has(stone.color))
			_reject(state, target, wrong.slice(0, payment.size()).map(func(stone): return stone.id), id + " wrong color")
		var hand_id: int = state.hand[0].id
		var count: int = state.stones.size()
		test.equal(engine.validate_card_play(state, hand_id, target, payment), {"ok": true}, id + " preflight")
		test.check(engine.play_card(state, hand_id, target, payment), id + " exact payment")
		test.equal(state.stones.size(), count - payment.size() + 2, id + " spend once and replenish")
		test.check(state.stones.all(func(stone): return stone.id not in payment), id + " consumes selected IDs")
		test.equal(state.discard, [id], id + " adds played card to discard")
		test.equal(state.hand.size(), 0 if id == "deliberate" else 1, id + " replacement timing")
		var after: Dictionary = state.duplicate(true)
		test.check(not engine.play_card(state, hand_id, target, payment), id + " stale card ID")
		test.equal(state, after, id + " stale play is atomic")
	return true

func payment_rejection_reasons() -> bool:
	var state = _ready_card("bloodlust", ["red", "blue", "blue"])
	var cost: Dictionary = engine.cards.bloodlust.cost
	var ids: Array = state.stones.map(func(stone): return stone.id)
	var before: Dictionary = state.duplicate(true)
	var deficit: Dictionary = engine.payment_status(state, cost, ids.slice(1))
	test.equal(deficit.missingColors, {"red": 1}, "wrong-color deficit")
	test.equal(deficit.excessCount, 1, "unusable excess stone")
	test.equal(engine.payment_status(state, cost, ids.slice(0, 1)).missingGeneric, 1, "missing generic stone")
	test.check(engine.payment_status(state, cost, [ids[0], ids[0]]).invalidSelection, "duplicate selection flag")
	test.equal(state, before, "payment diagnostics are pure")
	state = _ready_card("lightning")
	var id: int = state.hand[0].id
	var target: Dictionary = {"fighterId": state.fighters[0].id}
	var payment: Array = [state.stones[0].id]
	var lightning_cost: Dictionary = engine.cards.lightning.cost
	test.check(engine.can_pay_cost(state, lightning_cost, [float(payment[0])]), "float stone ID equals its integer ID")
	test.check(not engine.can_pay_cost(state, lightning_cost, [payment[0], float(payment[0])]), "equal numeric stone IDs cannot repeat")
	var unchanged: Dictionary = state.duplicate(true)
	test.check(not engine.play_card(state, float(id) + 0.5, target, payment), "fractional hand ID cannot match an integer card")
	test.equal(state, unchanged, "fractional hand ID rejection is atomic")
	test.equal(engine.validate_card_play(state, id, target, [state.stones[1].id]).reason, "invalid-payment", "payment rejection")
	test.equal(engine.validate_card_play(state, id, target, payment), {"ok": true}, "target preflight")
	state.fighters[0].hp = 0
	test.equal(engine.validate_card_play(state, id, target, payment).reason, "target-dead", "dead target reason")
	test.equal(engine.validate_card_play(state, id, {"fighterId": "missing"}, payment).reason, "target-missing", "unknown target reason")
	_reject(state, target, payment, "revalidate target at submission")
	state = _ready_card("lightning", ["blue"])
	test.equal(engine.validate_card_play(state, state.hand[0].id, {"fighterId": state.fighters[0].id},
		[state.stones[0].id]).reason, "insufficient-stones", "missing red in entire pool")
	return true

func card_command_phases() -> bool:
	for phase in ["ready", "finished", "survivor", "timeout"]:
		for status in ([phase] if phase in ["ready", "finished"] else ["running", "paused"]):
			for id in ["lightning", "sword"]:
				var state = _ready_card(id)
				state.status = status
				if phase == "survivor":
					for fighter in state.fighters.slice(1):
						fighter.hp = 0
				if phase == "timeout":
					state.time = engine.balance.matchDuration
				if phase in ["survivor", "timeout"]:
					state.arrows.append({"id": state.nextId, "ownerId": state.fighters[0].id,
						"x": 0, "y": 0, "vx": 1, "vy": 0, "damage": 10, "expiresAt": state.time + 2})
				var before: Dictionary = state.duplicate(true)
				test.check(not _cast(state), phase + "/" + status + "/" + id)
				for payment in [[], [999], [state.stones[0].id, state.stones[0].id], [state.stones[0].id]]:
					test.check(not engine.redraw_stones(state, state.hand[0].id, payment), phase + " redraw rejected")
				test.equal(state, before, phase + " rejected commands preserve state")
	return true

func lightning_and_growth() -> bool:
	var state = _ready_card("lightning")
	var fighter: Dictionary = state.fighters[0]
	fighter.shield = true
	fighter.parryUntil = 10
	var stamina: float = fighter.stamina
	var hp: float = fighter.hp
	test.check(_cast(state), "lightning cast")
	test.equal(fighter.hp, hp - engine.balance.lightningDamage, "lightning bypasses shield and parry")
	test.equal(fighter.stamina, stamina, "physical defense did not consume stamina")
	_deal(state, "growth", ["green", "blue", "red"])
	fighter.hp = fighter.maxHp
	_reject(state, {"fighterId": fighter.id}, state.stones.map(func(stone): return stone.id), "full health")
	fighter.hp -= 2
	test.check(_cast(state), "growth cast")
	test.equal(fighter.hp, fighter.maxHp, "healing capped")
	return true

func bloodlust_refresh() -> bool:
	var state = _ready_card("bloodlust")
	var fighter: Dictionary = state.fighters[0]
	for other in state.fighters:
		other.speed = 0
		other.nextAttack = INF
	var base: float = engine.attack_damage(fighter)
	test.check(_cast(state), "bloodlust cast")
	engine.advance_arena(state, 2)
	_deal(state, "bloodlust", ["red", "blue"])
	test.check(_cast(state), "refresh bloodlust")
	test.equal(fighter.buffs.size(), 1, "refresh does not stack")
	test.near(fighter.buffs[0].until, 2 + engine.balance.bloodlustDuration, "refresh deadline")
	test.near(engine.attack_damage(fighter), base + engine.balance.bloodlustDamage, "bonus damage")
	engine.toggle_arena(state)
	var frozen: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 20)
	test.equal(state, frozen, "pause freezes buff")
	engine.toggle_arena(state)
	engine.advance_arena(state, engine.balance.bloodlustDuration + 0.1)
	test.equal(fighter.buffs, [], "expired buff removed")
	test.near(engine.attack_damage(fighter), base, "attack restored")
	return true

func intuition_draw_order() -> bool:
	var state = _ready_card("intuition")
	state.deck = ["bow", "spear"]
	state.discard = ["shield"]
	var before: Dictionary = state.duplicate(true)
	var blue: int = state.stones[1].id
	test.equal(engine.validate_card_play(state, state.hand[0].id, {}, [blue]), {"ok": true}, "intuition preflight")
	test.equal(state, before, "preflight is pure")
	_reject(state, {"x": 0, "y": 0}, [blue], "intuition must be untargeted")
	test.check(engine.play_card(state, state.hand[0].id, {}, [blue]), "intuition cast")
	test.equal(state.hand[0].cardId, "spear", "first replacement")
	var upcoming: Array = engine.known_upcoming_cards(state)
	test.equal(upcoming.size(), 2, "preview uses recycled pile")
	test.equal(upcoming[0], "bow", "first known card")
	test.check(upcoming[1] in ["intuition", "shield"], "second known card recycled")
	test.check(_cast(state), "spear delivery")
	test.equal(state.hand[0].cardId, upcoming[0], "delivery draws preview")
	test.check(engine.redraw_stones(state, state.hand[0].id, [state.stones[0].id]), "stone exchange")
	test.equal(state.hand[0].cardId, upcoming[1], "redraw draws preview")
	test.equal(engine.known_upcoming_cards(state), [], "known cards consumed")
	return true

func deliberation_transaction() -> bool:
	var state = _ready_card("deliberate")
	state.deck = ["stone", "bow", "bow"]
	var blue: int = state.stones[1].id
	test.check(engine.play_card(state, state.hand[0].id, {}, [blue]), "deliberate paid")
	var offer: Dictionary = state.pendingDeliberation
	test.equal(offer.candidates, ["bow", "bow", "stone"], "holds all candidates")
	test.equal(state.status, "paused", "deliberation pauses")
	var pending: Dictionary = state.duplicate(true)
	test.check(not engine.choose_deliberation(state, offer.duplicate(true), 0), "reject copied offer")
	test.check(not engine.choose_deliberation(state, offer, 3), "reject invalid index")
	engine.toggle_arena(state)
	engine.advance_arena(state, 1)
	test.equal(state, pending, "offer freezes commands and clock")
	test.check(engine.choose_deliberation(state, offer, 1), "choose real offer")
	test.equal(state.hand[0].cardId, "bow", "chosen card received")
	test.equal(state.status, "running", "resumes original running state")
	test.equal(state.stones, pending.stones, "choice does not charge twice")
	test.check(not engine.choose_deliberation(state, offer, 0), "reject stale offer")
	return true

func empty_offers_and_recycling() -> bool:
	for id in ["deliberate", "intuition"]:
		var state = _ready_card(id, ["blue"])
		state.deck.clear()
		state.discard.clear()
		_reject(state, {}, [state.stones[0].id], id + " empty deck")
		state.discard.append("bow")
		engine.toggle_arena(state)
		test.check(engine.play_card(state, state.hand[0].id, {}, [state.stones[0].id]), id + " recycles prior discard")
		if id == "deliberate":
			test.equal(state.pendingDeliberation.candidates, ["bow"], "played card is ineligible")
			test.check(engine.choose_deliberation(state, state.pendingDeliberation, 0), "choose recycled card")
			test.equal(state.status, "paused", "initial pause preserved")
	var seeded: Dictionary = engine.create_arena(42)
	test.equal(seeded.hand.size(), 3, "opening hand")
	test.equal(seeded.stones.size(), 3, "opening stones")
	for index in range(engine.cards.size() * 6):
		var cards: Array = seeded.deck + seeded.discard + seeded.hand.map(func(card): return card.cardId)
		test.equal(cards.size(), engine.cards.size() * 2, "finite deck")
		for id in engine.cards:
			test.equal(cards.count(id), 2, id + " conserved across reshuffles")
		seeded.discard.append(seeded.hand.pop_front().cardId)
		engine.draw_card(seeded)
	return true

func redraw_clock() -> bool:
	var state = _ready_card("lightning")
	var before: Array = state.stones.duplicate(true)
	engine.advance_arena(state, 0.5)
	test.equal(state.stones, before, "no passive stones")
	engine.toggle_arena(state)
	test.check(engine.redraw_stones(state, state.hand[0].id, [state.stones[0].id, state.stones[1].id]), "paused redraw")
	test.equal(state.stones.size(), 4, "N becomes N+1")
	var frozen: Dictionary = state.duplicate(true)
	test.check(not engine.redraw_stones(state, state.hand[0].id, [state.stones[0].id]), "redraw cooldown")
	engine.advance_arena(state, 10)
	test.equal(state, frozen, "pause freezes redraw cooldown")
	engine.toggle_arena(state)
	engine.advance_arena(state, engine.balance.redrawCooldown + 0.1)
	test.check(engine.redraw_stones(state, state.hand[0].id, [state.stones[0].id]), "cooldown expires in game time")
	return true

func bear_trap_transaction() -> bool:
	var state = _ready_card("bear-trap")
	var ids: Array = state.stones.slice(0, 2).map(func(stone): return stone.id)
	for target in [{}, {"x": NAN, "y": 0}, {"x": engine.throw_target_radius + 0.001, "y": 0}]:
		_reject(state, target, ids, "invalid bear-trap target")
	test.check(_cast(state), "empty-ground bear trap")
	test.equal(state.traps.size(), 1, "immediate trap placement")
	test.equal(state.items, [], "trap does not create a delivery")
	test.equal(state.get("latestThrow"), null, "no delivery feedback")
	return true
