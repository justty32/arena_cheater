extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")

const DUNG_TICK_EPSILON = 1e-9

static func has_pending_dung_tick(fighter: Dictionary) -> bool:
	var damage = fighter.get("dungDamage")
	return fighter.hp > 0 and damage != null and damage.nextTickAt <= damage.until + DUNG_TICK_EPSILON

static func has_pending_dung_damage(state: Dictionary) -> bool:
	return state.fighters.any(func(f): return has_pending_dung_tick(f))

static func has_buff(fighter: Dictionary, kind: String) -> bool:
	return fighter.buffs.any(func(buff): return buff.kind == kind)

static func sync_stamina(ctx: Config, fighter: Dictionary, time: float) -> void:
	fighter.buffs = fighter.buffs.filter(func(buff): return buff.until > time)
	fighter.maxStamina = fighter.baseMaxStamina * (ctx.balance.weaknessStamina if has_buff(fighter, "weakness") else 1.0)
	fighter.stamina = minf(fighter.stamina, fighter.maxStamina)

static func apply_dung_status(ctx: Config, state: Dictionary, target: Dictionary) -> void:
	var until: float = state.time + ctx.balance.dungDuration
	var previous = target.get("dungDamage")
	var next_tick: float = state.time + ctx.balance.dungInterval
	if previous != null and state.time <= previous.until + DUNG_TICK_EPSILON:
		next_tick = previous.nextTickAt
	target.dungDamage = {"nextTickAt": next_tick, "until": until}
	var weakness_until = until
	for buff in target.buffs:
		if buff.kind == "weakness":
			weakness_until = maxf(weakness_until, buff.until)
	target.buffs = target.buffs.filter(func(buff): return buff.kind != "weakness")
	target.buffs.append({"kind": "weakness", "until": weakness_until})
	sync_stamina(ctx, target, state.time)

static func advance_control(ctx: Config, state: Dictionary, fighter: Dictionary) -> bool:
	if fighter.hp <= 0:
		fighter.pose = "dead"
		fighter.erase("knockback")
		return true
	if fighter.pose == "airborne":
		var flight = fighter.get("knockback")
		if flight != null:
			var progress = clampf((state.time - flight.start) / (flight.until - flight.start), 0, 1)
			fighter.x = flight.fromX + (flight.toX - flight.fromX) * progress
			fighter.y = flight.fromY + (flight.toY - flight.fromY) * progress
			Geometry.clamp_fighter(ctx, fighter)
		if state.time >= fighter.poseUntil:
			fighter.erase("knockback")
			fighter.pose = "fallen"
			fighter.poseUntil += ctx.balance.fallenDuration
		if fighter.pose == "airborne":
			return true
	if fighter.pose == "fallen":
		if state.time >= fighter.poseUntil:
			fighter.pose = "rising"
			fighter.poseUntil += ctx.balance.risingDuration
		if fighter.pose == "fallen":
			return true
	if fighter.pose == "rising":
		if state.time < fighter.poseUntil:
			return true
		fighter.pose = "idle"
	return false
