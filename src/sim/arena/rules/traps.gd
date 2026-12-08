extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Damage = preload("res://src/sim/arena/rules/damage.gd")

const TRAP_CLOCK_EPSILON = 1e-9

static func place_trap(ctx: Config, state: Dictionary, point: Dictionary, kind: String) -> void:
	var armed_at = state.time + ctx.balance.trapArm
	state.traps.append({
		"id": state.nextId, "kind": kind, "x": point.x, "y": point.y,
		"armedAt": armed_at, "expiresAt": armed_at + ctx.balance.trapLifetime,
	})
	state.nextId += 1
	Feedback.arena_log(state, "已布置捕獸夾" if kind == "bear-trap" else "已布置刺洞")

static func trap_movement_start(state: Dictionary, started_at: float) -> Variant:
	for trap in state.traps:
		if state.time + TRAP_CLOCK_EPSILON >= trap.armedAt and started_at + TRAP_CLOCK_EPSILON < trap.expiresAt:
			var positions: Dictionary = {}
			for fighter in state.fighters:
				if fighter.hp > 0 and fighter.pose != "airborne":
					positions[fighter.id] = {"x": fighter.x, "y": fighter.y}
			return positions
	return null

static func _trap_step_point(start: Dictionary, finish: Dictionary, fraction: float) -> Dictionary:
	return {
		"x": start.x + (finish.x - start.x) * fraction,
		"y": start.y + (finish.y - start.y) * fraction,
	}

static func advance_traps(ctx: Config, state: Dictionary, started_at: float, positions: Variant) -> void:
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
					var contact = Geometry.swept_circle_time(from_point, until_point, trap, trap, ctx.spike_pit_radius)
					if contact == null:
						continue
					contact_at = active_from + (active_until - active_from) * contact
				elif Geometry.distance(fighter, trap) > ctx.spike_pit_radius:
					continue
				if contact_at + TRAP_CLOCK_EPSILON >= trap.expiresAt:
					continue
				if first == null or contact_at < first_time or (contact_at == first_time and fighter.id < first.id):
					first = fighter
					first_time = contact_at
		if first != null:
			_trigger_trap(ctx, state, trap, first)
		elif not expired:
			remaining.append(trap)
	state.traps = remaining

static func _trigger_trap(ctx: Config, state: Dictionary, trap: Dictionary, fighter: Dictionary) -> void:
	var roots = trap.kind == "bear-trap"
	var damage = ctx.balance.bearTrapDamage if roots else ctx.balance.spikeDamage
	var trap_name = "捕獸夾" if roots else "刺洞"
	Damage.apply_health_damage(ctx, state, fighter, damage)
	var rooted = roots and fighter.hp > 0
	if rooted:
		fighter.rootedUntil = state.time + ctx.balance.trapRoot
	var damage_text = Feedback.format_hp(damage)
	Feedback.effect(state, fighter, "%s −%s%s" % [trap_name, damage_text, " · 定身" if rooted else ""], "#87c6bd" if roots else "#b59980")
	Feedback.arena_log(state, "%s踩中%s，受到 %s 點傷害%s" % [fighter.name, trap_name, damage_text, "，定身 3 秒" if rooted else ""])
