extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const CardPlay = preload("res://src/sim/arena/rules/card_play.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Equipment = preload("res://src/sim/arena/rules/equipment.gd")
const Damage = preload("res://src/sim/arena/rules/damage.gd")
const Tactics = preload("res://src/sim/arena/opponents/tactics.gd")
const Candidates = preload("res://src/sim/arena/opponents/candidates.gd")
const Resources = preload("res://src/sim/arena/opponents/resources.gd")

static func choose_offer(ctx: Config, session: Dictionary, ally: Dictionary, candidates: Array) -> int:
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
		var missing = Resources.missing(ctx.cards[candidates[i]].cost, counts, session.stones.size())
		if missing < least_missing:
			least_missing = missing
			easiest = i
	return choose(ctx, preview, ally).get("handId", easiest)

static func choose(ctx: Config, session: Dictionary, ally: Dictionary) -> Dictionary:
	return plan(ctx, session, ally, false).get("play", {})

static func plan(ctx: Config, session: Dictionary, ally: Dictionary, allow_exchange: bool) -> Dictionary:
	var context = Tactics.assess(ctx, session, ally)
	var best: Dictionary = {}
	var keep = {}
	var options = {}
	var waiting_for_window = false
	for entry in session.hand:
		var card: Dictionary = ctx.cards[entry.cardId]
		if not options.has(card.id):
			options[card.id] = _options(ctx, session, ally, card, context)
		var payment = Resources.payment(ctx, session, entry)
		if payment != null and card.target == "ground" and not ctx.throw_profiles[card.id].disposable:
			if _pickup_delay(ctx, session, ally) > 0 and options[card.id].is_empty():
				# Hold equipment only if recovery would actually open a safe delivery.
				var recovered = ally.duplicate()
				recovered.pose = "idle"
				if not _equipment(ctx, session, recovered, card).is_empty():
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
			if CardPlay.validate_card_play(ctx, session, entry.id, candidate.target, payment).ok:
				best = candidate.duplicate()
				best.merge({"handId": entry.id, "cardId": card.id, "payment": payment})
	if not best.is_empty():
		return {"play": best}
	if allow_exchange and not waiting_for_window:
		return {"exchange": Resources.exchange(ctx, session, keep)}
	return {}

static func _option(target: Dictionary, label: String, score: float) -> Dictionary:
	return {"target": target, "label": label, "score": score}

static func _options(ctx: Config, state: Dictionary, ally: Dictionary, card: Dictionary, context: Dictionary) -> Array:
	if card.target == "self":
		if card.id == "intuition" and state.knownUpcomingCount > 0:
			return []
		return [_option({}, state.name, 1)]
	if card.id == "growth":
		var heal = _option({"fighterId": ally.id}, ally.name, Tactics.heal_value(ctx, context, ally))
		var after = minf(ally.maxHp, ally.hp + ctx.balance.growthHeal)
		heal.rescue = context.inFlight >= ally.hp and context.incoming < after
		return [heal]
	if card.id == "bloodlust":
		return [_option({"fighterId": ally.id}, ally.name, Tactics.buff_value(ctx, context, state, ally))]
	if card.target == "ground" and not ctx.throw_profiles[card.id].disposable:
		return _equipment(ctx, state, ally, card)
	var options: Array = []
	if card.target == "area":
		for center in Candidates.area_centers(context.enemies, ally, card):
			var hits: Array = Geometry.area_spell_targets(ctx, state.fighters, card, center)
			if hits.is_empty() or hits.has(ally):
				continue
			var value = 0.0
			var prevented = 0.0
			for enemy in hits:
				value += Tactics.damage_value(ctx, context, enemy, card.damage)
				if enemy.hp <= card.damage:
					prevented += float(context.attacks.get(enemy.id, 0.0))
			var option = _option(center, hits[0].name, value)
			option.prevented = prevented
			options.append(option)
		return options
	for enemy in context.enemies:
		match card.target:
			"fighter":
				var score = Tactics.damage_value(ctx, context, enemy, ctx.balance.lightningDamage)
				var option = _option({"fighterId": enemy.id}, enemy.name, score)
				if enemy.hp <= ctx.balance.lightningDamage:
					option.prevented = context.attacks.get(enemy.id, 0.0)
				options.append(option)
			"trap":
				var aim = Candidates.predicted(ctx, state, enemy, ctx.balance.trapArm)
				var supporter = Candidates.predicted(ctx, state, ally, ctx.balance.trapArm)
				if Geometry.distance(aim, supporter) <= ctx.spike_pit_radius + ally.radius:
					continue
				if state.traps.any(func(t): return Geometry.distance(t, aim) < ctx.spike_pit_radius):
					continue
				if Geometry.is_trap_target(ctx, card, aim):
					options.append(_option(aim, enemy.name, Tactics.trap_value(ctx, context, state, card, enemy)))
			"ground":
				var aim = Candidates.predicted(ctx, state, enemy, Candidates.flight_duration(ctx, enemy))
				if not Geometry.is_throwable_target(ctx, card, aim):
					continue
				var duration = Candidates.flight_duration(ctx, aim)
				var first = Candidates.first_fighter(ctx, state, aim, duration)
				if first == null or first.id != enemy.id:
					continue
				var score = Tactics.projectile_value(ctx, context, state, card, enemy)
				if Candidates.crosses_item(ctx, state, aim, duration):
					score *= 0.25
				options.append(_option(aim, enemy.name, score / (1.0 + duration)))
	return options

static func _pickup_delay(ctx: Config, state: Dictionary, ally: Dictionary) -> float:
	if ally.pose not in ["fallen", "rising", "airborne"]:
		return 0.0
	var ready_at: float = ally.poseUntil
	if ally.pose == "airborne":
		ready_at += ctx.balance.fallenDuration
	if ally.pose != "rising":
		ready_at += ctx.balance.risingDuration
	return maxf(0.0, ready_at - state.time)

static func _equipment(ctx: Config, state: Dictionary, ally: Dictionary, card: Dictionary) -> Array:
	if not Equipment.can_equip(ally, card.id):
		return []
	var duration = Candidates.flight_duration(ctx, ally)
	var delay = _pickup_delay(ctx, state, ally)
	var dest = Candidates.predicted(ctx, state, ally, duration)
	var gap: float = ally.radius + ctx.balance.pickupGap
	for item in state.items:
		if item.weapon == card.id and Geometry.distance({"x": item.toX, "y": item.toY}, dest) <= gap:
			return []
	var options: Array = []
	for offset in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var aim = {"x": dest.x + offset.x * gap * 0.95, "y": dest.y + offset.y * gap * 0.95}
		if not Geometry.is_throwable_target(ctx, card, aim):
			continue
		duration = Candidates.flight_duration(ctx, aim)
		if delay > duration:
			continue
		var first = Candidates.first_fighter(ctx, state, aim, duration)
		if first != null and (first.id != ally.id or ctx.throw_profiles[card.id].damage > 0):
			continue
		if Candidates.crosses_item(ctx, state, aim, duration):
			continue
		var d: float = Geometry.distance(Candidates.predicted(ctx, state, ally, duration), aim)
		if d > gap:
			continue
		var contested = false
		for rival in state.fighters:
			if rival.id != ally.id and Equipment.can_equip(rival, card.id):
				if Geometry.distance(Candidates.predicted(ctx, state, rival, duration), aim) <= d:
					contested = true
					break
		if not contested:
			options.append(_option(aim, ally.name, Damage.attack_damage(ctx, ally) / (1 + d + duration)))
	return options
