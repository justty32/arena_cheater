extends RefCounted
## Utility uses effective hit points. A lethal intervention additionally
## removes the opponent's next attack; saving the ally preserves its turn.

const Config = preload("res://src/sim/arena/config.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Equipment = preload("res://src/sim/arena/rules/equipment.gd")
const SimBase = preload("res://src/sim/common/sim_base.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")
const Damage = preload("res://src/sim/arena/rules/damage.gd")

static func attacking(ctx: Config, state: Dictionary, enemy: Dictionary, ally: Dictionary) -> bool:
	var distance: float = Geometry.distance(enemy, ally)
	var bow: bool = enemy.weapon == "bow"
	if enemy.pose == "attack":
		var hit_reach: float = ctx.balance.bowCenterReach if bow else (
			enemy.radius + ally.radius + ctx.balance[enemy.weapon + "HitGap"])
		return enemy.get("targetId") == ally.id and distance <= hit_reach
	if enemy.pose in ["airborne", "fallen", "rising"] or state.time < enemy.nextAttack:
		return false
	if enemy.pose in ["hit", "block", "parry"] and state.time < enemy.poseUntil:
		return false
	var reach: float = ctx.balance.bowCenterReach if bow else (
		enemy.radius + ally.radius + ctx.balance[enemy.weapon + "StartGap"])
	var cost: float = ctx.balance.get(enemy.weapon + "StaminaCost", ctx.balance.attackStamina)
	if distance > reach or enemy.stamina < cost:
		return false
	var angle = atan2(ally.y - enemy.y, ally.x - enemy.x)
	if absf(angle_difference(enemy.facing, angle)) >= ctx.balance.attackAngle:
		return false
	# act() chooses the nearest living fighter; array order breaks ties.
	var nearest = null
	var best = INF
	for fighter in state.fighters:
		if fighter.id != enemy.id and fighter.hp > 0:
			var d: float = Geometry.distance(enemy, fighter)
			if d < best:
				best = d
				nearest = fighter
	if nearest == null or nearest.id != ally.id:
		return false
	for item in state.items:
		if item.landed and not ctx.throw_profiles[item.weapon].disposable and Equipment.can_equip(enemy, item.weapon):
			if Geometry.distance(enemy, item) < ctx.balance.pickupPreference:
				return false
	return true

static func _incoming_arrows(ctx: Config, state: Dictionary, ally: Dictionary) -> float:
	var hits: Array = []
	var arrows: Array = state.get("arrows", [])
	for index in range(arrows.size()):
		var arrow: Dictionary = arrows[index]
		var remaining: float = arrow.expiresAt - state.time
		if remaining <= 0 or arrow.ownerId == ally.id:
			continue
		var end = {"x": arrow.x + remaining * arrow.vx, "y": arrow.y + remaining * arrow.vy}
		var earliest = INF
		var target_id = ""
		for fighter in state.fighters:
			if fighter.hp <= 0 or fighter.id == arrow.ownerId:
				continue
			var contact = Geometry.swept_circle_time(arrow, end, fighter, fighter, fighter.radius + ctx.balance.arrowPadding)
			if contact != null and contact < earliest:
				earliest = contact
				target_id = fighter.id
		if target_id != ally.id:
			continue
		var step = maxi(1, ceili(remaining * earliest / SimBase.STEP))
		hits.append({"step": step, "index": index})
	# advance_arrows resolves a whole step in array order at the step-end clock.
	hits.sort_custom(func(a, b): return a.step < b.step if a.step != b.step else a.index < b.index)
	var stamina: float = ally.stamina
	var parry_until: float = ally.parryUntil
	var total = 0.0
	for hit in hits:
		var arrow: Dictionary = arrows[hit.index]
		var facing = cos(atan2(-arrow.vy, -arrow.vx) - ally.facing)
		var damage: float = arrow.damage
		if facing < ctx.balance.backFacingDot:
			damage *= ctx.balance.backMultiplier
		if ally.shield and facing >= ctx.balance.defendFacingDot and ally.pose not in ["airborne", "fallen", "rising"]:
			if parry_until > state.time + hit.step * SimBase.STEP and stamina >= ctx.balance.parryStamina:
				parry_until = 0.0
				stamina -= ctx.balance.parryStamina
				continue
			if stamina >= ctx.balance.blockStamina:
				stamina -= ctx.balance.blockStamina
				damage *= ctx.balance.blockMultiplier
		total += maxf(0.01, Feedback.hundredths(damage)) if damage > 0 else 0.0
	return total

static func assess(ctx: Config, session: Dictionary, ally: Dictionary) -> Dictionary:
	var enemies = []
	var nearest = INF
	var in_flight = _incoming_arrows(ctx, session, ally)
	var incoming = in_flight
	var attacks = {}
	for enemy in session.fighters:
		if enemy.hp <= 0 or enemy.id == ally.id:
			continue
		enemies.append(enemy)
		nearest = minf(nearest, Geometry.distance(ally, enemy))
		if attacking(ctx, session, enemy, ally):
			var damage: float = Damage.attack_damage(ctx, enemy)
			attacks[enemy.id] = damage
			incoming += damage
	return {"enemies": enemies, "nearest": nearest, "incoming": incoming, "inFlight": in_flight, "attacks": attacks}

static func damage_value(ctx: Config, context: Dictionary, enemy: Dictionary, raw: float) -> float:
	var effective = minf(enemy.hp, raw)
	if effective <= 0:
		return 0
	if raw >= enemy.hp:
		return effective + Damage.attack_damage(ctx, enemy) + float(context.attacks.get(enemy.id, 0))
	return effective

static func heal_value(ctx: Config, context: Dictionary, ally: Dictionary) -> float:
	var restored = minf(ally.maxHp - ally.hp, ctx.balance.growthHeal)
	if restored <= 0:
		return 0
	if context.incoming >= ally.hp and context.incoming < ally.hp + restored:
		return restored + context.incoming
	return restored

static func buff_value(ctx: Config, context: Dictionary, state: Dictionary, ally: Dictionary) -> float:
	var duration: float = ctx.balance.bloodlustDuration
	for buff in ally.buffs:
		if buff.kind == "bloodlust":
			duration -= maxf(0, buff.until - state.time)
	if ally.pose in ["fallen", "rising", "airborne"]:
		duration -= maxf(0, ally.poseUntil - state.time)
	if context.enemies.is_empty() or duration <= 0:
		return 0
	var reach: float = ctx.balance.bowCenterReach if ally.weapon == "bow" else (
		ally.radius + context.enemies[0].radius + ctx.balance[ally.weapon + "StartGap"])
	var travel = maxf(0, context.nearest - reach) / maxf(0.01, ally.speed)
	var active = duration - maxf(travel, ally.nextAttack - state.time)
	if active <= 0:
		return 0
	var attacks = ceili(active / ctx.balance[ally.weapon + "Cooldown"])
	if ally.weapon == "bow":
		attacks = mini(attacks, ally.ammo)
	return attacks * float(ctx.balance.bloodlustDamage)

static func trap_value(ctx: Config, context: Dictionary, state: Dictionary, card: Dictionary, enemy: Dictionary) -> float:
	if card.id == "spike-pit":
		return damage_value(ctx, context, enemy, ctx.balance.spikeDamage)
	var damage = damage_value(ctx, context, enemy, ctx.balance.bearTrapDamage)
	if enemy.hp <= ctx.balance.bearTrapDamage:
		return damage
	var armed_at: float = state.time + ctx.balance.trapArm
	var coverage = maxf(0, enemy.get("rootedUntil", 0.0) - armed_at)
	var extra = maxf(0, ctx.balance.trapRoot - coverage)
	# A root restricts movement only. A fighter already in attack range can
	# still swing, so its current attack never counts as prevented damage.
	return damage + extra if enemy.pose == "walk" else damage

static func projectile_value(ctx: Config, context: Dictionary, state: Dictionary, card: Dictionary, enemy: Dictionary) -> float:
	var profile: Dictionary = ctx.throw_profiles[card.id]
	var value = damage_value(ctx, context, enemy, profile.damage)
	if card.id == "dung" and enemy.hp > profile.damage:
		var covered = maxf(0, enemy.get("dungDamage", {}).get("until", 0.0) - state.time)
		var extra = maxf(0, ctx.balance.dungDuration - covered)
		var ticks = floori(extra / ctx.balance.dungInterval)
		value += minf(enemy.hp - profile.damage, ticks * ctx.balance.dungDamage)
	return value
