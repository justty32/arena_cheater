extends RefCounted
## Utility uses effective hit points. A lethal intervention additionally
## removes the opponent's next attack; saving the ally preserves its turn.

static func attacking(engine, state: Dictionary, enemy: Dictionary, ally: Dictionary) -> bool:
	var distance: float = engine.distance(enemy, ally)
	var bow: bool = enemy.weapon == "bow"
	if enemy.pose == "attack":
		var hit_reach: float = engine.balance.bowCenterReach if bow else (
			enemy.radius + ally.radius + engine.balance[enemy.weapon + "HitGap"])
		return enemy.get("targetId") == ally.id and distance <= hit_reach
	if enemy.pose in ["airborne", "fallen", "rising"] or state.time < enemy.nextAttack:
		return false
	if enemy.pose in ["hit", "block", "parry"] and state.time < enemy.poseUntil:
		return false
	var reach: float = engine.balance.bowCenterReach if bow else (
		enemy.radius + ally.radius + engine.balance[enemy.weapon + "StartGap"])
	var cost: float = engine.balance.get(enemy.weapon + "StaminaCost", engine.balance.attackStamina)
	if distance > reach or enemy.stamina < cost:
		return false
	var angle = atan2(ally.y - enemy.y, ally.x - enemy.x)
	if absf(angle_difference(enemy.facing, angle)) >= engine.balance.attackAngle:
		return false
	# act() chooses the nearest living fighter; array order breaks ties.
	var nearest = null
	var best = INF
	for fighter in state.fighters:
		if fighter.id != enemy.id and fighter.hp > 0:
			var d: float = engine.distance(enemy, fighter)
			if d < best:
				best = d
				nearest = fighter
	if nearest == null or nearest.id != ally.id:
		return false
	for item in state.items:
		if item.landed and not engine.throw_profiles[item.weapon].disposable and engine.can_equip(enemy, item.weapon):
			if engine.distance(enemy, item) < engine.balance.pickupPreference:
				return false
	return true

static func _incoming_arrows(engine, state: Dictionary, ally: Dictionary) -> float:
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
			var contact = engine.swept_circle_time(arrow, end, fighter, fighter, fighter.radius + engine.balance.arrowPadding)
			if contact != null and contact < earliest:
				earliest = contact
				target_id = fighter.id
		if target_id != ally.id:
			continue
		var step = maxi(1, ceili(remaining * earliest / engine.STEP))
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
		if facing < engine.balance.backFacingDot:
			damage *= engine.balance.backMultiplier
		if ally.shield and facing >= engine.balance.defendFacingDot and ally.pose not in ["airborne", "fallen", "rising"]:
			if parry_until > state.time + hit.step * engine.STEP and stamina >= engine.balance.parryStamina:
				parry_until = 0.0
				stamina -= engine.balance.parryStamina
				continue
			if stamina >= engine.balance.blockStamina:
				stamina -= engine.balance.blockStamina
				damage *= engine.balance.blockMultiplier
		total += maxf(0.01, engine.hundredths(damage)) if damage > 0 else 0.0
	return total

static func assess(engine, session: Dictionary, ally: Dictionary) -> Dictionary:
	var enemies = []
	var nearest = INF
	var in_flight = _incoming_arrows(engine, session, ally)
	var incoming = in_flight
	var attacks = {}
	for enemy in session.fighters:
		if enemy.hp <= 0 or enemy.id == ally.id:
			continue
		enemies.append(enemy)
		nearest = minf(nearest, engine.distance(ally, enemy))
		if attacking(engine, session, enemy, ally):
			var damage: float = engine.attack_damage(enemy)
			attacks[enemy.id] = damage
			incoming += damage
	return {"enemies": enemies, "nearest": nearest, "incoming": incoming, "inFlight": in_flight, "attacks": attacks}

static func damage_value(engine, context: Dictionary, enemy: Dictionary, raw: float) -> float:
	var effective = minf(enemy.hp, raw)
	if effective <= 0:
		return 0
	if raw >= enemy.hp:
		return effective + engine.attack_damage(enemy) + float(context.attacks.get(enemy.id, 0))
	return effective

static func heal_value(engine, context: Dictionary, ally: Dictionary) -> float:
	var restored = minf(ally.maxHp - ally.hp, engine.balance.growthHeal)
	if restored <= 0:
		return 0
	if context.incoming >= ally.hp and context.incoming < ally.hp + restored:
		return restored + context.incoming
	return restored

static func buff_value(engine, context: Dictionary, state: Dictionary, ally: Dictionary) -> float:
	var duration: float = engine.balance.bloodlustDuration
	for buff in ally.buffs:
		if buff.kind == "bloodlust":
			duration -= maxf(0, buff.until - state.time)
	if ally.pose in ["fallen", "rising", "airborne"]:
		duration -= maxf(0, ally.poseUntil - state.time)
	if context.enemies.is_empty() or duration <= 0:
		return 0
	var reach: float = engine.balance.bowCenterReach if ally.weapon == "bow" else (
		ally.radius + context.enemies[0].radius + engine.balance[ally.weapon + "StartGap"])
	var travel = maxf(0, context.nearest - reach) / maxf(0.01, ally.speed)
	var active = duration - maxf(travel, ally.nextAttack - state.time)
	if active <= 0:
		return 0
	var attacks = ceili(active / engine.balance[ally.weapon + "Cooldown"])
	if ally.weapon == "bow":
		attacks = mini(attacks, ally.ammo)
	return attacks * float(engine.balance.bloodlustDamage)

static func trap_value(engine, context: Dictionary, state: Dictionary, card: Dictionary, enemy: Dictionary) -> float:
	if card.id == "spike-pit":
		return damage_value(engine, context, enemy, engine.balance.spikeDamage)
	var damage = damage_value(engine, context, enemy, engine.balance.bearTrapDamage)
	if enemy.hp <= engine.balance.bearTrapDamage:
		return damage
	var armed_at: float = state.time + engine.balance.trapArm
	var coverage = maxf(0, enemy.get("rootedUntil", 0.0) - armed_at)
	var extra = maxf(0, engine.balance.trapRoot - coverage)
	# A root restricts movement only. A fighter already in attack range can
	# still swing, so its current attack never counts as prevented damage.
	return damage + extra if enemy.pose == "walk" else damage

static func projectile_value(engine, context: Dictionary, state: Dictionary, card: Dictionary, enemy: Dictionary) -> float:
	var profile: Dictionary = engine.throw_profiles[card.id]
	var value = damage_value(engine, context, enemy, profile.damage)
	if card.id == "dung" and enemy.hp > profile.damage:
		var covered = maxf(0, enemy.get("dungDamage", {}).get("until", 0.0) - state.time)
		var extra = maxf(0, engine.balance.dungDuration - covered)
		var ticks = floori(extra / engine.balance.dungInterval)
		value += minf(enemy.hp - profile.damage, ticks * engine.balance.dungDamage)
	return value
