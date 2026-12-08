extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Outcome = preload("res://src/sim/arena/rules/outcome.gd")
const Deck = preload("res://src/sim/arena/rules/deck.gd")
const Stones = preload("res://src/sim/arena/rules/stones.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Damage = preload("res://src/sim/arena/rules/damage.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")
const Traps = preload("res://src/sim/arena/rules/traps.gd")
const Throws = preload("res://src/sim/arena/rules/throws.gd")

static func can_use_cards(ctx: Config, state: Dictionary) -> bool:
	return (state.status == "running" or state.status == "paused") and not Outcome.is_resolving_arena(ctx, state) and not state.has("pendingDeliberation")

static func begin_deliberation(ctx: Config, state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> void:
	var played_card = Deck.spend_card(state, hand_card_id, stone_ids)
	Stones.draw_stones(state, ctx.balance.playStones)
	var candidates: Array = []
	for draw_index in range(int(ctx.balance.deliberateCount)):
		var card_id = Deck.take_top_card(state)
		if card_id == null:
			break
		candidates.append(card_id)
	# Recycle only cards already discarded before drawing the candidates.
	state.discard.append(played_card)
	state.pendingDeliberation = {"candidates": candidates, "resumeOnChoice": state.status == "running"}
	state.status = "paused"

static func choose_deliberation(state: Dictionary, offer: Variant, index: Variant) -> bool:
	if not state.has("pendingDeliberation") or not is_same(state.pendingDeliberation, offer) or state.status != "paused":
		return false
	if not (index is int or index is float) or not is_finite(index) or floorf(index) != index:
		return false
	if index < 0 or index >= offer.candidates.size():
		return false
	Deck.add_hand_card(state, offer.candidates[int(index)])
	for i in range(offer.candidates.size()):
		if i != index:
			state.discard.append(offer.candidates[i])
	state.erase("pendingDeliberation")
	if offer.resumeOnChoice:
		state.status = "running"
	return true

static func keep_deliberation_paused(state: Dictionary) -> void:
	if state.has("pendingDeliberation"):
		state.pendingDeliberation.resumeOnChoice = false

static func redraw_stones(ctx: Config, state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> bool:
	if stone_ids.is_empty() or not can_use_cards(ctx, state) or state.time < state.redrawAvailableAt:
		return false
	if Deck.hand_card_index(state, hand_card_id) < 0:
		return false
	var available_ids: Dictionary = {}
	for stone in state.stones:
		available_ids[float(stone.id)] = true
	for id in stone_ids:
		if typeof(id) not in [TYPE_INT, TYPE_FLOAT] or not available_ids.erase(float(id)):
			return false
	Deck.consume_card(state, hand_card_id, stone_ids)
	Stones.draw_stones(state, stone_ids.size() + ctx.balance.redrawBonus)
	Deck.draw_card(state)
	state.redrawAvailableAt = state.time + ctx.redraw_cooldown
	return true

static func _card_rejection(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}

static func card_fighter(state: Dictionary, target: Dictionary) -> Variant:
	for fighter in state.fighters:
		if fighter.id == target.get("fighterId"):
			return fighter
	return null

static func validate_card_play(ctx: Config, state: Dictionary, hand_card_id: Variant, target: Dictionary, stone_ids: Array) -> Dictionary:
	if state.status == "ready":
		return _card_rejection("not-started")
	if state.status == "finished":
		return _card_rejection("finished")
	if state.has("pendingDeliberation"):
		return _card_rejection("deliberation-pending")
	if Outcome.is_resolving_arena(ctx, state):
		return _card_rejection("resolving")
	var index = Deck.hand_card_index(state, hand_card_id)
	var card = ctx.cards.get(state.hand[index].cardId) if index >= 0 else null
	if card == null:
		return _card_rejection("card-missing")
	match card.target:
		"self":
			if target.has("x") or target.has("y") or target.has("fighterId"):
				return _card_rejection("invalid-point")
			if state.deck.is_empty() and state.discard.is_empty():
				return _card_rejection("empty-deck")
		"fighter":
			if not target.has("fighterId"):
				return _card_rejection("target-required")
			var fighter = card_fighter(state, target)
			if fighter == null:
				return _card_rejection("target-missing")
			if fighter.hp <= 0:
				return _card_rejection("target-dead")
			if card.id == "growth" and fighter.hp >= fighter.maxHp:
				return _card_rejection("target-full-health")
		_:
			if not target.has("x") or not target.has("y"):
				return _card_rejection("target-required")
			var x = target.x
			var y = target.y
			if not (x is int or x is float) or not (y is int or y is float) or not is_finite(x) or not is_finite(y):
				return _card_rejection("invalid-point")
			var limit = ctx.arena_radius if card.target == "area" else ctx.throw_target_radius
			var inside = Geometry.is_trap_target(ctx, card, target) if card.target == "trap" else Geometry.hypot2(x, y) <= limit
			if not inside:
				return _card_rejection("outside-arena")
			if card.target == "area" and Geometry.area_spell_targets(ctx, state.fighters, card, target).is_empty():
				return _card_rejection("empty-area")
			if card.target == "ground" and not Geometry.is_throwable_target(ctx, card, target):
				return _card_rejection("out-of-range")
	if Stones.find_payment(state, card.cost) == null:
		return _card_rejection("insufficient-stones")
	if not Stones.can_pay_cost(state, card.cost, stone_ids):
		return _card_rejection("invalid-payment")
	return {"ok": true}

static func play_card(ctx: Config, state: Dictionary, hand_card_id: Variant, target: Dictionary, stone_ids: Array) -> bool:
	if not validate_card_play(ctx, state, hand_card_id, target, stone_ids).ok:
		return false
	var card: Dictionary = ctx.cards[state.hand[Deck.hand_card_index(state, hand_card_id)].cardId]
	if card.id == "deliberate":
		begin_deliberation(ctx, state, hand_card_id, stone_ids)
		return true
	Deck.consume_card(state, hand_card_id, stone_ids)
	match card.target:
		"fighter":
			var fighter: Dictionary = card_fighter(state, target)
			match card.id:
				"lightning":
					Damage.apply_health_damage(ctx, state, fighter, ctx.balance.lightningDamage)
				"bloodlust":
					fighter.buffs = fighter.buffs.filter(func(buff): return buff.kind != "bloodlust")
					fighter.buffs.append({"kind": "bloodlust", "until": state.time + ctx.balance.bloodlustDuration})
				"growth":
					fighter.hp = minf(fighter.maxHp, fighter.hp + ctx.balance.growthHeal)
			Feedback.effect(state, fighter, card.name, card.color, "spell")
			Feedback.arena_log(state, "%s → %s" % [card.name, fighter.name])
		"area":
			var targets: Array = Geometry.area_spell_targets(ctx, state.fighters, card, target)
			for fighter in targets:
				Damage.apply_health_damage(ctx, state, fighter, card.damage)
				Feedback.effect(state, fighter, "−%s" % Feedback.format_hp(card.damage), "#f0a393")
			state.effects.append({
				"id": state.nextId, "x": target.x, "y": target.y, "at": state.time,
				"kind": "area", "areaRadius": card.areaRadius, "cardId": card.id,
				"text": card.name, "color": card.color,
			})
			state.nextId += 1
			Feedback.arena_log(state, "%s命中 %d 名鬥士" % [card.name, targets.size()])
		"trap":
			Traps.place_trap(ctx, state, target, card.id)
		"ground":
			Throws.launch_item(ctx, state, hand_card_id, card, target)
	Stones.draw_stones(state, ctx.balance.playStones)
	Deck.draw_card(state)
	if card.id == "intuition":
		Deck.reveal_upcoming_cards(ctx, state)
	return true
