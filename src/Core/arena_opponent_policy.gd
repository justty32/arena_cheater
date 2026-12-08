extends RefCounted

static func choose_offer(engine, session: Dictionary, ally: Dictionary, candidates: Array) -> int:
	# Model the next decision with offer indices as temporary hand IDs.
	# choose() only reads inventory and world state.
	var preview = session.duplicate()
	preview.erase("pendingDeliberation")
	preview.status = "running"
	preview.hand = []
	var easiest = 0
	var least_missing = INF
	var colors: Dictionary = {}
	for stone in session.stones:
		colors[stone.color] = colors.get(stone.color, 0) + 1
	for i in range(candidates.size()):
		preview.hand.append({"id": i, "cardId": candidates[i]})
		var cost: Dictionary = engine.cards[candidates[i]].cost
		var total: int = cost.generic
		var missing_colors = 0
		for color in cost.colored:
			total += int(cost.colored[color])
			missing_colors += maxi(0, cost.colored[color] - colors.get(color, 0))
		var missing = maxi(missing_colors, total - session.stones.size())
		if missing < least_missing:
			least_missing = missing
			easiest = i
	var best = choose(engine, preview, ally)
	return best.get("handId", easiest)

static func choose(engine, session: Dictionary, ally: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for hand_card in session.hand:
		var card: Dictionary = engine.cards[hand_card.cardId]
		var payment = engine.find_payment(session, card.cost)
		if payment == null:
			continue
		for candidate in _candidates(engine, session, ally, card):
			if candidate.score <= best.get("score", -INF):
				continue
			if engine.validate_card_play(session, hand_card.id, candidate.target, payment).ok:
				best = candidate
				best.merge({"handId": hand_card.id, "cardId": card.id, "payment": payment})
	return best

static func _option(target: Dictionary, label: String, score: float) -> Dictionary:
	return {"target": target, "label": label, "score": score}

static func _candidates(engine, session: Dictionary, ally: Dictionary, card: Dictionary) -> Array:
	if card.target == "self":
		if card.id == "intuition" and session.knownUpcomingCount > 0:
			return []
		return [_option({}, session.name, 25)]
	if card.id == "growth":
		return [_option({"fighterId": ally.id}, ally.name, 65 + ally.maxHp - ally.hp)]
	if card.id == "bloodlust":
		if engine.has_buff(ally, "bloodlust"):
			return []
		return [_option({"fighterId": ally.id}, ally.name, 55)]
	if card.target == "ground" and not engine.throw_profiles[card.id].disposable:
		return _equipment(engine, session, ally, card)
	var options: Array = []
	for enemy in session.fighters:
		if enemy.hp <= 0 or enemy.id == ally.id:
			continue
		var point = {"x": enemy.x, "y": enemy.y}
		var priority: float = 8.0 / (1 + engine.distance(ally, enemy)) + 5.0 * (1 - enemy.hp / enemy.maxHp)
		match card.target:
			"fighter":
				options.append(_option({"fighterId": enemy.id}, enemy.name, 50 + priority))
			"area":
				var hits: Array = engine.area_spell_targets(session.fighters, card, point)
				if not hits.is_empty() and not hits.has(ally):
					options.append(_option(point, enemy.name, 42 + 10 * hits.size() + priority))
			"trap":
				if engine.distance(point, ally) > engine.spike_pit_radius + ally.radius:
					if not session.traps.any(func(t): return engine.distance(t, point) < engine.spike_pit_radius):
						options.append(_option(point, enemy.name, 38 + priority))
			"ground":
				var contact = engine.preview_throw_contact(card, point, session.fighters)
				if contact != null and contact.id == enemy.id:
					options.append(_option(point, enemy.name, 43 + priority))
	return options

static func _equipment(engine, session: Dictionary, ally: Dictionary, card: Dictionary) -> Array:
	if not engine.can_equip(ally, card.id):
		return []
	var options: Array = []
	var gap: float = ally.radius + engine.balance.pickupGap
	for offset in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var point = {"x": ally.x + offset.x * gap * 0.95, "y": ally.y + offset.y * gap * 0.95}
		if not engine.is_throwable_target(card, point):
			continue
		var first = engine.preview_throw_contact(card, point, session.fighters)
		if first != null and (first.id != ally.id or engine.throw_profiles[card.id].damage > 0):
			continue
		var distance: float = engine.distance(ally, point)
		var rival_nearer = session.fighters.any(func(f):
			return f.id != ally.id and engine.can_equip(f, card.id) and engine.distance(f, point) <= distance)
		if not rival_nearer:
			options.append(_option(point, ally.name, 51 - distance))
	return options
