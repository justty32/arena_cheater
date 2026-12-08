extends "res://src/Core/arena_combat.gd"

const TRAP_CLOCK_EPSILON = 1e-9


func is_two_handed(weapon: String) -> bool:
	return weapon == "club" or weapon == "bow"


func can_equip(fighter: Dictionary, weapon: String) -> bool:
	if fighter.hp <= 0 or weapon == "fists":
		return false
	if weapon == "shield":
		return not fighter.shield and not is_two_handed(fighter.weapon)
	return fighter.weapon == "fists" and (not is_two_handed(weapon) or not fighter.shield)


func equip(fighter: Dictionary, weapon: String) -> void:
	if not can_equip(fighter, weapon):
		return
	if weapon == "shield":
		fighter.shield = true
		return
	fighter.weapon = weapon
	fighter.ammo = balance.bowAmmo if weapon == "bow" else 0
	fighter.durability = balance.clubDurability if weapon == "club" else 0


func _shuffle_cards(state: Dictionary, pile: Array) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j = floori(random(state) * (i + 1))
		var card_id = pile[i]
		pile[i] = pile[j]
		pile[j] = card_id


func _take_top_card(state: Dictionary) -> Variant:
	if state.deck.is_empty() and not state.discard.is_empty():
		state.deck = state.discard.duplicate()
		state.discard.clear()
		_shuffle_cards(state, state.deck)
		state.knownUpcomingCount = 0
	if state.deck.is_empty():
		return null
	if state.knownUpcomingCount > 0:
		state.knownUpcomingCount -= 1
	return state.deck.pop_back()


func _add_hand_card(state: Dictionary, card_id: String) -> void:
	state.hand.append({"id": state.nextId, "cardId": card_id})
	state.nextId += 1


func draw_card(state: Dictionary) -> void:
	var card_id = _take_top_card(state)
	if card_id != null:
		_add_hand_card(state, card_id)


func reveal_upcoming_cards(state: Dictionary) -> void:
	if state.deck.size() < balance.intuitionCount and not state.discard.is_empty():
		var recycled: Array = state.discard.duplicate()
		state.discard.clear()
		_shuffle_cards(state, recycled)
		# Draws pop from the end, so the original top stays ahead of recycled cards.
		recycled.append_array(state.deck)
		state.deck = recycled
	state.knownUpcomingCount = mini(balance.intuitionCount, state.deck.size())


func known_upcoming_cards(state: Dictionary) -> Array:
	if state.knownUpcomingCount == 0:
		return []
	var upcoming: Array = state.deck.slice(-state.knownUpcomingCount)
	upcoming.reverse()
	return upcoming


func initialize_cards(state: Dictionary) -> void:
	state.deck = []
	for card_id in cards:
		for copy_index in range(int(balance.deckCopies)):
			state.deck.append(card_id)
	_shuffle_cards(state, state.deck)
	for draw_index in range(int(balance.initialHand)):
		draw_card(state)
	draw_stones(state, balance.initialStones)


func can_use_cards(state: Dictionary) -> bool:
	return (state.status == "running" or state.status == "paused") and not is_resolving_arena(state) and not state.has("pendingDeliberation")


func find_payment(state: Dictionary, cost: Dictionary) -> Variant:
	var selected: Array = []
	for color in COLORS:
		var remaining: int = cost.colored.get(color, 0)
		for stone in state.stones:
			if remaining == 0:
				break
			if stone.color == color:
				selected.append(stone.id)
				remaining -= 1
		if remaining != 0:
			return null
	var remaining_generic: int = cost.generic
	for stone in state.stones:
		if remaining_generic == 0:
			break
		if not selected.has(stone.id):
			selected.append(stone.id)
			remaining_generic -= 1
	return selected if remaining_generic == 0 else null


func payment_status(state: Dictionary, cost: Dictionary, stone_ids: Array) -> Dictionary:
	var ids: Dictionary = {}
	for id in stone_ids:
		ids[float(id) if id is int else id] = true
	var stones: Array = state.stones.filter(func(stone): return ids.has(float(stone.id)))
	var invalid_selection = ids.size() != stone_ids.size() or stones.size() != ids.size()
	var missing_colors: Dictionary = {}
	var colored_count = 0
	var matched = 0
	for color in COLORS:
		var required: int = cost.colored.get(color, 0)
		var available = 0
		for stone in stones:
			if stone.color == color:
				available += 1
		colored_count += required
		matched += mini(required, available)
		if available < required:
			missing_colors[color] = required - available
	var unallocated = stones.size() - matched
	var missing_generic = maxi(0, cost.generic - unallocated)
	var excess_count = maxi(0, unallocated - cost.generic)
	return {
		"valid": not invalid_selection and missing_colors.is_empty() and missing_generic == 0 and excess_count == 0,
		"selectedCount": stone_ids.size(), "requiredCount": cost.generic + colored_count,
		"missingColors": missing_colors, "missingGeneric": missing_generic,
		"excessCount": excess_count, "invalidSelection": invalid_selection,
	}


func can_pay_cost(state: Dictionary, cost: Dictionary, stone_ids: Array) -> bool:
	return payment_status(state, cost, stone_ids).valid


func _hand_card_index(state: Dictionary, hand_card_id: Variant) -> int:
	if typeof(hand_card_id) not in [TYPE_INT, TYPE_FLOAT]:
		return -1
	for i in range(state.hand.size()):
		if state.hand[i].id == hand_card_id:
			return i
	return -1


func _spend_card(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> String:
	var card: Dictionary = state.hand.pop_at(_hand_card_index(state, hand_card_id))
	var spent: Dictionary = {}
	for id in stone_ids:
		spent[float(id)] = true
	state.stones = state.stones.filter(func(stone): return not spent.has(float(stone.id)))
	return card.cardId


func consume_card(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> void:
	state.discard.append(_spend_card(state, hand_card_id, stone_ids))


func begin_deliberation(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> void:
	var played_card = _spend_card(state, hand_card_id, stone_ids)
	draw_stones(state, balance.playStones)
	var candidates: Array = []
	for draw_index in range(int(balance.deliberateCount)):
		var card_id = _take_top_card(state)
		if card_id == null:
			break
		candidates.append(card_id)
	# Recycle only cards already discarded before drawing the candidates.
	state.discard.append(played_card)
	state.pendingDeliberation = {"candidates": candidates, "resumeOnChoice": state.status == "running"}
	state.status = "paused"


func choose_deliberation(state: Dictionary, offer: Variant, index: Variant) -> bool:
	if not state.has("pendingDeliberation") or not is_same(state.pendingDeliberation, offer) or state.status != "paused":
		return false
	if not (index is int or index is float) or not is_finite(index) or floorf(index) != index:
		return false
	if index < 0 or index >= offer.candidates.size():
		return false
	_add_hand_card(state, offer.candidates[int(index)])
	for i in range(offer.candidates.size()):
		if i != index:
			state.discard.append(offer.candidates[i])
	state.erase("pendingDeliberation")
	if offer.resumeOnChoice:
		state.status = "running"
	return true


func keep_deliberation_paused(state: Dictionary) -> void:
	if state.has("pendingDeliberation"):
		state.pendingDeliberation.resumeOnChoice = false


func redraw_stones(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> bool:
	if stone_ids.is_empty() or not can_use_cards(state) or state.time < state.redrawAvailableAt:
		return false
	if _hand_card_index(state, hand_card_id) < 0:
		return false
	var available_ids: Dictionary = {}
	for stone in state.stones:
		available_ids[float(stone.id)] = true
	for id in stone_ids:
		if typeof(id) not in [TYPE_INT, TYPE_FLOAT] or not available_ids.erase(float(id)):
			return false
	consume_card(state, hand_card_id, stone_ids)
	draw_stones(state, stone_ids.size() + balance.redrawBonus)
	draw_card(state)
	state.redrawAvailableAt = state.time + redraw_cooldown
	return true


func _card_rejection(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


func _card_fighter(state: Dictionary, target: Dictionary) -> Variant:
	for fighter in state.fighters:
		if fighter.id == target.get("fighterId"):
			return fighter
	return null


func validate_card_play(state: Dictionary, hand_card_id: Variant, target: Dictionary, stone_ids: Array) -> Dictionary:
	if state.status == "ready":
		return _card_rejection("not-started")
	if state.status == "finished":
		return _card_rejection("finished")
	if state.has("pendingDeliberation"):
		return _card_rejection("deliberation-pending")
	if is_resolving_arena(state):
		return _card_rejection("resolving")
	var index = _hand_card_index(state, hand_card_id)
	var card = cards.get(state.hand[index].cardId) if index >= 0 else null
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
			var fighter = _card_fighter(state, target)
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
			var limit = arena_radius if card.target == "area" else throw_target_radius
			var inside = is_trap_target(card, target) if card.target == "trap" else hypot2(x, y) <= limit
			if not inside:
				return _card_rejection("outside-arena")
			if card.target == "area" and area_spell_targets(state.fighters, card, target).is_empty():
				return _card_rejection("empty-area")
			if card.target == "ground" and not is_throwable_target(card, target):
				return _card_rejection("out-of-range")
	if find_payment(state, card.cost) == null:
		return _card_rejection("insufficient-stones")
	if not can_pay_cost(state, card.cost, stone_ids):
		return _card_rejection("invalid-payment")
	return {"ok": true}


func play_card(state: Dictionary, hand_card_id: Variant, target: Dictionary, stone_ids: Array) -> bool:
	if not validate_card_play(state, hand_card_id, target, stone_ids).ok:
		return false
	var card: Dictionary = cards[state.hand[_hand_card_index(state, hand_card_id)].cardId]
	if card.id == "deliberate":
		begin_deliberation(state, hand_card_id, stone_ids)
		return true
	consume_card(state, hand_card_id, stone_ids)
	match card.target:
		"fighter":
			var fighter: Dictionary = _card_fighter(state, target)
			match card.id:
				"lightning":
					apply_health_damage(state, fighter, balance.lightningDamage)
				"bloodlust":
					fighter.buffs = fighter.buffs.filter(func(buff): return buff.kind != "bloodlust")
					fighter.buffs.append({"kind": "bloodlust", "until": state.time + balance.bloodlustDuration})
				"growth":
					fighter.hp = minf(fighter.maxHp, fighter.hp + balance.growthHeal)
			effect(state, fighter, card.name, card.color, "spell")
			arena_log(state, "%s → %s" % [card.name, fighter.name])
		"area":
			var targets: Array = area_spell_targets(state.fighters, card, target)
			for fighter in targets:
				apply_health_damage(state, fighter, card.damage)
				effect(state, fighter, "−%s" % format_hp(card.damage), "#f0a393")
			state.effects.append({
				"id": state.nextId, "x": target.x, "y": target.y, "at": state.time,
				"kind": "area", "areaRadius": card.areaRadius, "cardId": card.id,
				"text": card.name, "color": card.color,
			})
			state.nextId += 1
			arena_log(state, "%s命中 %d 名鬥士" % [card.name, targets.size()])
		"trap":
			place_trap(state, target, card.id)
		"ground":
			_launch_item(state, hand_card_id, card, target)
	draw_stones(state, balance.playStones)
	draw_card(state)
	if card.id == "intuition":
		reveal_upcoming_cards(state)
	return true


func _launch_item(state: Dictionary, hand_card_id: Variant, card: Dictionary, aim: Dictionary) -> void:
	var item_id: int = state.nextId
	state.nextId += 1
	state.items.append({
		"id": item_id, "weapon": card.id, "x": throw_origin.x, "y": throw_origin.y,
		"fromX": throw_origin.x, "fromY": throw_origin.y, "toX": aim.x, "toY": aim.y,
		"launched": state.time,
		"landsAt": state.time + distance(throw_origin, aim) / balance.throwSpeed + balance.throwDelay,
		"landed": false,
	})
	state.latestThrow = {
		"itemId": item_id, "handCardId": hand_card_id, "itemKind": card.id, "launchedAt": state.time,
	}
	if throw_profiles[card.id].disposable:
		arena_log(state, "投擲%s" % card.name)
	else:
		arena_log(state, "投送%s，任何鬥士都能搶走它" % card.name)


func place_trap(state: Dictionary, point: Dictionary, kind: String) -> void:
	var armed_at = state.time + balance.trapArm
	state.traps.append({
		"id": state.nextId, "kind": kind, "x": point.x, "y": point.y,
		"armedAt": armed_at, "expiresAt": armed_at + balance.trapLifetime,
	})
	state.nextId += 1
	arena_log(state, "已布置捕獸夾" if kind == "bear-trap" else "已布置刺洞")


func trap_movement_start(state: Dictionary, started_at: float) -> Variant:
	for trap in state.traps:
		if state.time + TRAP_CLOCK_EPSILON >= trap.armedAt and started_at + TRAP_CLOCK_EPSILON < trap.expiresAt:
			var positions: Dictionary = {}
			for fighter in state.fighters:
				if fighter.hp > 0 and fighter.pose != "airborne":
					positions[fighter.id] = {"x": fighter.x, "y": fighter.y}
			return positions
	return null


func _trap_step_point(start: Dictionary, finish: Dictionary, fraction: float) -> Dictionary:
	return {
		"x": start.x + (finish.x - start.x) * fraction,
		"y": start.y + (finish.y - start.y) * fraction,
	}


func advance_traps(state: Dictionary, started_at: float, positions: Variant) -> void:
	var duration: float = state.time - started_at
	var remaining: Array = []
	# Resolve in placement order, including when an earlier trap kills a candidate.
	for trap in state.traps:
		var active_from = maxf(started_at, minf(state.time, trap.armedAt))
		var active_until = minf(state.time, trap.expiresAt)
		var expired = state.time + TRAP_CLOCK_EPSILON >= trap.expiresAt
		var first = null
		var first_time: float = INF
		if positions != null and state.time + TRAP_CLOCK_EPSILON >= trap.armedAt and active_until >= active_from:
			var from_fraction = (active_from - started_at) / duration if duration > 0.0 else 0.0
			var until_fraction = (active_until - started_at) / duration if duration > 0.0 else 1.0
			for fighter in state.fighters:
				if fighter.hp <= 0 or fighter.pose == "airborne":
					continue
				var start = positions.get(fighter.id)
				var contact_at: float = state.time
				if start != null:
					var from_point: Dictionary = start if from_fraction == 0.0 else _trap_step_point(start, fighter, from_fraction)
					var until_point: Dictionary = fighter if until_fraction == 1.0 else _trap_step_point(start, fighter, until_fraction)
					var contact = swept_circle_time(from_point, until_point, trap, trap, spike_pit_radius)
					if contact == null:
						continue
					contact_at = active_from + (active_until - active_from) * contact
				elif distance(fighter, trap) > spike_pit_radius:
					continue
				if contact_at + TRAP_CLOCK_EPSILON >= trap.expiresAt:
					continue
				if first == null or contact_at < first_time or (contact_at == first_time and fighter.id < first.id):
					first = fighter
					first_time = contact_at
		if first != null:
			_trigger_trap(state, trap, first)
		elif not expired:
			remaining.append(trap)
	state.traps = remaining


func _trigger_trap(state: Dictionary, trap: Dictionary, fighter: Dictionary) -> void:
	var roots = trap.kind == "bear-trap"
	var damage = balance.bearTrapDamage if roots else balance.spikeDamage
	var trap_name = "捕獸夾" if roots else "刺洞"
	apply_health_damage(state, fighter, damage)
	var rooted = roots and fighter.hp > 0
	if rooted:
		fighter.rootedUntil = state.time + balance.trapRoot
	var damage_text = format_hp(damage)
	effect(state, fighter, "%s −%s%s" % [trap_name, damage_text, " · 定身" if rooted else ""], "#87c6bd" if roots else "#b59980")
	arena_log(state, "%s踩中%s，受到 %s 點傷害%s" % [fighter.name, trap_name, damage_text, "，定身 3 秒" if rooted else ""])
