extends RefCounted

const Resources = preload("arena_opponent_resources.gd")
const Geometry = preload("arena_opponent_geometry.gd")
const Tactics = preload("arena_opponent_tactics.gd")

static func choose_offer(engine, session: Dictionary, ally: Dictionary, candidates: Array) -> int:
	var preview = session.duplicate()
	# A standalone offer preview may omit empty world collections.
	preview.get_or_add("items", [])
	preview.get_or_add("traps", [])
	preview.erase("pendingDeliberation")
	preview.status = "running"
	preview.hand = []
	var counts = Resources.inventory(session.stones)
	var easiest = 0
	var least_missing = INF
	for i in range(candidates.size()):
		preview.hand.append({"id": i, "cardId": candidates[i]})
		var missing = Resources.missing(engine.cards[candidates[i]].cost, counts, session.stones.size())
		if missing < least_missing:
			least_missing = missing
			easiest = i
	return choose(engine, preview, ally).get("handId", easiest)

static func choose(engine, session: Dictionary, ally: Dictionary) -> Dictionary:
	return plan(engine, session, ally, false).get("play", {})

static func plan(engine, session: Dictionary, ally: Dictionary, allow_exchange: bool) -> Dictionary:
	var context = Tactics.assess(engine, session, ally)
	var best: Dictionary = {}
	var keep = {}
	var options = {}
	var waiting_for_window = false
	for entry in session.hand:
		var card: Dictionary = engine.cards[entry.cardId]
		if not options.has(card.id):
			options[card.id] = _options(engine, session, ally, card, context)
		var payment = Resources.payment(engine, session, entry)
		if payment != null and card.target == "ground" and not engine.throw_profiles[card.id].disposable:
			if _pickup_delay(engine, session, ally) > 0 and options[card.id].is_empty():
				# Hold equipment only if recovery would actually open a safe delivery.
				var recovered = ally.duplicate()
				recovered.pose = "idle"
				if not _equipment(engine, session, recovered, card).is_empty():
					waiting_for_window = true
		keep[entry.id] = 0.0
		for candidate in options[card.id]:
			keep[entry.id] = maxf(keep[entry.id], candidate.score)
			if payment == null or candidate.score <= 0:
				continue
			if not best.is_empty():
				var rescue: bool = candidate.get("rescue", false)
				var prior_rescue: bool = best.get("rescue", false)
				if prior_rescue and not rescue:
					continue
				if prior_rescue == rescue and best.score > candidate.score:
					continue
				if prior_rescue == rescue and best.score == candidate.score:
					var prevented: float = candidate.get("prevented", 0.0)
					var previous: float = best.get("prevented", 0.0)
					if prevented < previous or (prevented == previous and best.handId <= entry.id):
						continue
			if engine.validate_card_play(session, entry.id, candidate.target, payment).ok:
				best = candidate.duplicate()
				best.merge({"handId": entry.id, "cardId": card.id, "payment": payment})
	if not best.is_empty():
		return {"play": best}
	if allow_exchange and not waiting_for_window:
		return {"exchange": Resources.exchange(engine, session, keep)}
	return {}

static func _option(target: Dictionary, label: String, score: float) -> Dictionary:
	return {"target": target, "label": label, "score": score}

static func _options(engine, state: Dictionary, ally: Dictionary, card: Dictionary, ctx: Dictionary) -> Array:
	if card.target == "self":
		if card.id == "intuition" and state.knownUpcomingCount > 0:
			return []
		return [_option({}, state.name, 1)]
	if card.id == "growth":
		var heal = _option({"fighterId": ally.id}, ally.name, Tactics.heal_value(engine, ctx, ally))
		var after = minf(ally.maxHp, ally.hp + engine.balance.growthHeal)
		heal.rescue = ctx.inFlight >= ally.hp and ctx.incoming < after
		return [heal]
	if card.id == "bloodlust":
		return [_option({"fighterId": ally.id}, ally.name, Tactics.buff_value(engine, ctx, state, ally))]
	if card.target == "ground" and not engine.throw_profiles[card.id].disposable:
		return _equipment(engine, state, ally, card)
	var options: Array = []
	if card.target == "area":
		for center in Geometry.area_centers(engine, ctx.enemies, ally, card):
			var hits: Array = engine.area_spell_targets(state.fighters, card, center)
			if hits.is_empty() or hits.has(ally):
				continue
			var value = 0.0
			var prevented = 0.0
			for enemy in hits:
				value += Tactics.damage_value(engine, ctx, enemy, card.damage)
				if enemy.hp <= card.damage:
					prevented += float(ctx.attacks.get(enemy.id, 0.0))
			var option = _option(center, hits[0].name, value)
			option.prevented = prevented
			options.append(option)
		return options
	for enemy in ctx.enemies:
		match card.target:
			"fighter":
				var score = Tactics.damage_value(engine, ctx, enemy, engine.balance.lightningDamage)
				var option = _option({"fighterId": enemy.id}, enemy.name, score)
				if enemy.hp <= engine.balance.lightningDamage:
					option.prevented = ctx.attacks.get(enemy.id, 0.0)
				options.append(option)
			"trap":
				var aim = Geometry.predicted(engine, state, enemy, engine.balance.trapArm)
				var supporter = Geometry.predicted(engine, state, ally, engine.balance.trapArm)
				if engine.distance(aim, supporter) <= engine.spike_pit_radius + ally.radius:
					continue
				if state.traps.any(func(t): return engine.distance(t, aim) < engine.spike_pit_radius):
					continue
				if engine.is_trap_target(card, aim):
					options.append(_option(aim, enemy.name, Tactics.trap_value(engine, ctx, state, card, enemy)))
			"ground":
				var aim = Geometry.predicted(engine, state, enemy, Geometry.flight_duration(engine, enemy))
				if not engine.is_throwable_target(card, aim):
					continue
				var duration = Geometry.flight_duration(engine, aim)
				var first = Geometry.first_fighter(engine, state, aim, duration)
				if first == null or first.id != enemy.id:
					continue
				var score = Tactics.projectile_value(engine, ctx, state, card, enemy)
				if Geometry.crosses_item(engine, state, aim, duration):
					score *= 0.25
				options.append(_option(aim, enemy.name, score / (1.0 + duration)))
	return options

static func _pickup_delay(engine, state: Dictionary, ally: Dictionary) -> float:
	if ally.pose not in ["fallen", "rising", "airborne"]:
		return 0.0
	var ready_at: float = ally.poseUntil
	if ally.pose == "airborne":
		ready_at += engine.balance.fallenDuration
	if ally.pose != "rising":
		ready_at += engine.balance.risingDuration
	return maxf(0.0, ready_at - state.time)

static func _equipment(engine, state: Dictionary, ally: Dictionary, card: Dictionary) -> Array:
	if not engine.can_equip(ally, card.id):
		return []
	var duration = Geometry.flight_duration(engine, ally)
	var delay = _pickup_delay(engine, state, ally)
	var dest = Geometry.predicted(engine, state, ally, duration)
	var gap: float = ally.radius + engine.balance.pickupGap
	for item in state.items:
		if item.weapon == card.id and engine.distance({"x": item.toX, "y": item.toY}, dest) <= gap:
			return []
	var options: Array = []
	for offset in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var aim = {"x": dest.x + offset.x * gap * 0.95, "y": dest.y + offset.y * gap * 0.95}
		if not engine.is_throwable_target(card, aim):
			continue
		duration = Geometry.flight_duration(engine, aim)
		if delay > duration:
			continue
		var first = Geometry.first_fighter(engine, state, aim, duration)
		if first != null and (first.id != ally.id or engine.throw_profiles[card.id].damage > 0):
			continue
		if Geometry.crosses_item(engine, state, aim, duration):
			continue
		var d: float = engine.distance(Geometry.predicted(engine, state, ally, duration), aim)
		if d > gap:
			continue
		var contested = false
		for rival in state.fighters:
			if rival.id != ally.id and engine.can_equip(rival, card.id):
				if engine.distance(Geometry.predicted(engine, state, rival, duration), aim) <= d:
					contested = true
					break
		if not contested:
			options.append(_option(aim, ally.name, engine.attack_damage(ally) / (1 + d + duration)))
	return options
