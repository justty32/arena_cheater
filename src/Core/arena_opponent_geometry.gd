extends RefCounted
## Short, deterministic estimates for choosing a point. No simulated ticks.

static func point(fighter: Dictionary) -> Dictionary:
	return {"x": fighter.x, "y": fighter.y}

static func predicted(engine, state: Dictionary, fighter: Dictionary, delay: float) -> Dictionary:
	var start = point(fighter)
	if fighter.pose != "walk" or delay <= 0:
		return start
	var seconds = maxf(0, delay - maxf(0, fighter.get("rootedUntil", 0.0) - state.time))
	var destination = engine._card_fighter(state, {"fighterId": fighter.get("targetId")})
	if destination == null or destination.hp <= 0:
		return start
	var d: float = engine.distance(fighter, destination)
	if d <= 0:
		return start
	var reach: float = engine.balance.bowCenterReach if fighter.weapon == "bow" else (
		fighter.radius + destination.radius + engine.balance[fighter.weapon + "StartGap"])
	var speed: float = fighter.speed
	if engine.has_buff(fighter, "haste"):
		speed *= engine.balance.hasteMultiplier
	var fraction = minf(speed * seconds, maxf(0, d - reach)) / d
	return {"x": lerpf(fighter.x, destination.x, fraction), "y": lerpf(fighter.y, destination.y, fraction)}

static func area_centers(engine, enemies: Array, ally: Dictionary, card: Dictionary) -> Array:
	var centers: Array = []
	for i in range(enemies.size()):
		var enemy: Dictionary = enemies[i]
		centers.append(point(enemy))
		var d: float = engine.distance(ally, enemy)
		# A small outward offset can exclude the supporter while retaining
		# this enemy. A coincident pair cannot be separated by any circle.
		if d > 0 and d <= card.areaRadius:
			var offset = (card.areaRadius + 0.001 - d) / d
			centers.append({"x": enemy.x + (enemy.x - ally.x) * offset,
				"y": enemy.y + (enemy.y - ally.y) * offset})
		for j in range(i):
			var other: Dictionary = enemies[j]
			if engine.distance(enemy, other) <= 2.0 * card.areaRadius:
				centers.append({"x": (enemy.x + other.x) * 0.5, "y": (enemy.y + other.y) * 0.5})
	return centers

static func flight_duration(engine, aim: Dictionary) -> float:
	return engine.distance(engine.throw_origin, aim) / engine.balance.throwSpeed + engine.balance.throwDelay

static func first_fighter(engine, state: Dictionary, aim: Dictionary, duration: float) -> Variant:
	var first = null
	var earliest = INF
	for f in state.fighters:
		if f.hp <= 0:
			continue
		var finish = predicted(engine, state, f, duration)
		var t = engine.swept_circle_time(engine.throw_origin, aim, f, finish, f.radius + engine.balance.throwPadding)
		if t != null and (t < earliest or (t == earliest and f.id < first.id)):
			earliest = t
			first = f
	return first

static func crosses_item(engine, state: Dictionary, aim: Dictionary, duration: float) -> bool:
	var grace: float = engine.balance.throwGrace
	for item in state.items:
		if item.landed:
			continue
		var start = maxf(grace, item.launched + grace - state.time)
		var end = minf(duration, item.landsAt - state.time)
		if end < start or duration <= 0:
			continue
		var origin: Dictionary = engine.throw_origin
		var a = {"x": lerpf(origin.x, aim.x, start / duration), "y": lerpf(origin.y, aim.y, start / duration)}
		var b = {"x": lerpf(origin.x, aim.x, end / duration), "y": lerpf(origin.y, aim.y, end / duration)}
		var p: Dictionary = engine._position_at(item, state.time + start)
		var q: Dictionary = engine._position_at(item, state.time + end)
		if engine.swept_circle_time(a, b, p, q, engine.balance.throwMutualPadding) != null:
			return true
	return false
