extends RefCounted
## Short, deterministic estimates for choosing a point. No simulated ticks.

const Config = preload("res://src/sim/arena/config.gd")
const CardPlay = preload("res://src/sim/arena/rules/card_play.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Status = preload("res://src/sim/arena/rules/status.gd")
const Throws = preload("res://src/sim/arena/rules/throws.gd")

static func point(fighter: Dictionary) -> Dictionary:
	return {"x": fighter.x, "y": fighter.y}

static func predicted(ctx: Config, state: Dictionary, fighter: Dictionary, delay: float) -> Dictionary:
	var start = point(fighter)
	if fighter.pose != "walk" or delay <= 0:
		return start
	var seconds = maxf(0, delay - maxf(0, fighter.get("rootedUntil", 0.0) - state.time))
	var destination = CardPlay.card_fighter(state, {"fighterId": fighter.get("targetId")})
	if destination == null or destination.hp <= 0:
		return start
	var d: float = Geometry.distance(fighter, destination)
	if d <= 0:
		return start
	var reach: float = ctx.balance.bowCenterReach if fighter.weapon == "bow" else (
		fighter.radius + destination.radius + ctx.balance[fighter.weapon + "StartGap"])
	var speed: float = fighter.speed
	if Status.has_buff(fighter, "haste"):
		speed *= ctx.balance.hasteMultiplier
	var fraction = minf(speed * seconds, maxf(0, d - reach)) / d
	return {"x": lerpf(fighter.x, destination.x, fraction), "y": lerpf(fighter.y, destination.y, fraction)}

static func area_centers(enemies: Array, ally: Dictionary, card: Dictionary) -> Array:
	var centers: Array = []
	for i in range(enemies.size()):
		var enemy: Dictionary = enemies[i]
		centers.append(point(enemy))
		var d: float = Geometry.distance(ally, enemy)
		# A small outward offset can exclude the supporter while retaining
		# this enemy. A coincident pair cannot be separated by any circle.
		if d > 0 and d <= card.areaRadius:
			var offset = (card.areaRadius + 0.001 - d) / d
			centers.append({"x": enemy.x + (enemy.x - ally.x) * offset,
				"y": enemy.y + (enemy.y - ally.y) * offset})
		for j in range(i):
			var other: Dictionary = enemies[j]
			if Geometry.distance(enemy, other) <= 2.0 * card.areaRadius:
				centers.append({"x": (enemy.x + other.x) * 0.5, "y": (enemy.y + other.y) * 0.5})
	return centers

static func flight_duration(ctx: Config, aim: Dictionary) -> float:
	return Geometry.distance(ctx.throw_origin, aim) / ctx.balance.throwSpeed + ctx.balance.throwDelay

static func first_fighter(ctx: Config, state: Dictionary, aim: Dictionary, duration: float) -> Variant:
	var first = null
	var earliest = INF
	for f in state.fighters:
		if f.hp <= 0:
			continue
		var finish = predicted(ctx, state, f, duration)
		var t = Geometry.swept_circle_time(ctx.throw_origin, aim, f, finish, f.radius + ctx.balance.throwPadding)
		if t != null and (t < earliest or (t == earliest and f.id < first.id)):
			earliest = t
			first = f
	return first

static func crosses_item(ctx: Config, state: Dictionary, aim: Dictionary, duration: float) -> bool:
	var grace: float = ctx.balance.throwGrace
	for item in state.items:
		if item.landed:
			continue
		var start = maxf(grace, item.launched + grace - state.time)
		var end = minf(duration, item.landsAt - state.time)
		if end < start or duration <= 0:
			continue
		var origin: Dictionary = ctx.throw_origin
		var a = {"x": lerpf(origin.x, aim.x, start / duration), "y": lerpf(origin.y, aim.y, start / duration)}
		var b = {"x": lerpf(origin.x, aim.x, end / duration), "y": lerpf(origin.y, aim.y, end / duration)}
		var p: Dictionary = Throws.position_at(item, state.time + start)
		var q: Dictionary = Throws.position_at(item, state.time + end)
		if Geometry.swept_circle_time(a, b, p, q, ctx.balance.throwMutualPadding) != null:
			return true
	return false
