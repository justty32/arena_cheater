extends RefCounted

var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [intuition_consumed_by_deliberation, single_preview_and_stale_offer, invalid_transactions, bear_trap_payment_rejections]

func _ready() -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	return state

func _hand(state: Dictionary, card: String, colors: Array) -> void:
	state.hand = [{"id": state.nextId, "cardId": card}]
	state.nextId += 1
	state.stones.clear()
	for color in colors:
		state.stones.append({"id": state.nextId, "color": color})
		state.nextId += 1

func intuition_consumed_by_deliberation() -> bool:
	var state = _ready()
	_hand(state, "intuition", ["blue", "blue", "red"])
	state.deck = ["sword", "bow", "shield", "deliberate"]
	state.discard.clear()
	var first_blue: int = state.stones[0].id
	var second_blue: int = state.stones[1].id
	var before: Dictionary = state.duplicate(true)
	test.equal(engine.validate_card_play(state, state.hand[0].id, {}, [first_blue]), {"ok": true}, "pure preview preflight")
	test.equal(state, before, "preflight does not draw")
	var stone_rng: Dictionary = state.duplicate(true)
	engine.draw_stones(stone_rng, engine.balance.playStones)
	test.check(engine.play_card(state, state.hand[0].id, {}, [first_blue]), "intuition resolves")
	test.equal(state.randomState, stone_rng.randomState, "known cards consume no RNG")
	test.equal(engine.known_upcoming_cards(state), ["shield", "bow"], "known cards before deliberate")
	test.check(engine.play_card(state, state.hand[0].id, {}, [second_blue]), "deliberate draws actual known cards")
	var offer: Dictionary = state.get("pendingDeliberation", {})
	test.equal(offer.get("candidates"), ["shield", "bow", "sword"], "offer begins with real preview order")
	test.equal(engine.known_upcoming_cards(state), [], "offer consumes all known cards")
	test.check(not engine.choose_deliberation(state, offer.duplicate(true), 1), "copied offer rejected")
	test.check(engine.choose_deliberation(state, offer, 1), "active offer accepted")
	test.equal(state.hand[0].cardId, "bow", "picked known card")
	return true

func single_preview_and_stale_offer() -> bool:
	var state = _ready()
	_hand(state, "intuition", ["red"])
	state.deck = ["spear"]
	state.discard.clear()
	var stone: int = state.stones[0].id
	var before: Dictionary = state.duplicate(true)
	test.equal(engine.validate_card_play(state, state.hand[0].id, {}, [stone]).get("reason"), "insufficient-stones", "intuition needs blue")
	test.check(not engine.play_card(state, state.hand[0].id, {}, [stone]), "cannot pay with red")
	test.equal(state, before, "wrong color leaves state unchanged")
	state.stones[0].color = "blue"
	engine.toggle_arena(state)
	test.check(engine.play_card(state, state.hand[0].id, {}, [stone]), "paused intuition with one draw")
	test.equal(state.status, "paused", "intuition preserves pause")
	test.equal(state.hand[0].cardId, "spear", "only existing draw enters hand")
	test.equal(engine.known_upcoming_cards(state), ["intuition"], "only one card available to preview")

	var old_state = _ready()
	var new_state = _ready()
	for sample in [old_state, new_state]:
		_hand(sample, "deliberate", ["blue"])
		sample.deck.clear()
		sample.discard = ["deliberate"]
		test.check(engine.play_card(sample, sample.hand[0].id, {}, [sample.stones[0].id]), "recycled identical offer")
	var old_offer: Dictionary = old_state.pendingDeliberation
	var new_offer: Dictionary = new_state.pendingDeliberation
	test.check(engine.choose_deliberation(old_state, old_offer, 0), "old offer initially accepted")
	before = new_state.duplicate(true)
	test.check(not engine.choose_deliberation(new_state, old_offer, 0), "identical offer from old round is stale")
	test.equal(new_state, before, "stale offer does not change state")
	engine.keep_deliberation_paused(new_state)
	test.check(engine.choose_deliberation(new_state, new_offer, 0), "current offer accepted")
	test.equal(new_state.status, "paused", "explicit pause kept after selection")
	return true

func invalid_transactions() -> bool:
	for status in ["ready", "finished", "paused", "running"]:
		var state = _ready()
		_hand(state, "lightning", ["red", "blue", "green"])
		state.status = status
		if status == "paused":
			state.time = engine.balance.matchDuration
		var id: int = state.hand[0].id
		var stone: int = state.stones[0].id
		var before: Dictionary = state.duplicate(true)
		test.check(not engine.play_card(state, id, {"fighterId": "missing"}, [stone]), status + " missing fighter")
		test.check(not engine.play_card(state, id, {"fighterId": state.fighters[0].id}, [999]), status + " unknown stone")
		for payment in [[], [stone, stone], [999]]:
			test.check(not engine.redraw_stones(state, id, payment), status + " invalid redraw")
		if status != "running":
			test.check(not engine.redraw_stones(state, id, [stone]), status + " phase blocks valid redraw")
		test.equal(state, before, status + " invalid commands retain full state")
	return true

func bear_trap_payment_rejections() -> bool:
	for reason in ["short", "extra", "duplicate", "missing", "outside", "invalid", "cancel", "ready", "finished", "resolving", "unaffordable"]:
		var state = _ready()
		_hand(state, "bear-trap", ["green", "red", "blue"])
		var ids: Array = state.stones.map(func(stone): return stone.id)
		var pay: Array = ids.slice(0, 2)
		var target = {"x": 0.0, "y": 0.0}
		match reason:
			"short":
				pay = [ids[0]]
			"extra":
				pay = ids
			"duplicate":
				pay = [ids[0], ids[0]]
			"missing":
				pay = [ids[0], -1]
			"outside":
				target.x = engine.throw_target_radius + 0.001
			"invalid":
				target.x = NAN
			"cancel":
				target = {}
			"resolving":
				for fighter in state.fighters.slice(1):
					fighter.hp = 0.0
			"unaffordable":
				state.stones.resize(1)
				pay = [ids[0]]
			_:
				state.status = reason
		var before: Dictionary = state.duplicate(true)
		var id: int = state.hand[0].id
		if reason == "unaffordable":
			test.equal(engine.validate_card_play(state, id, target, pay).get("reason"), "insufficient-stones", "pool cannot fund trap")
		test.check(not engine.play_card(state, id, target, pay), reason + " bear trap rejected")
		test.equal(state, before, reason + " preserves RNG, deck, and battlefield")
	return true
