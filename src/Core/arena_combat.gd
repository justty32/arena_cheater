extends "res://src/Core/arena_damage.gd"

func fire_arrow(state: Dictionary, fighter: Dictionary) -> void:
	if fighter.ammo <= 0 or fighter.hp <= 0:
		return
	var dx = cos(fighter.facing)
	var dy = sin(fighter.facing)
	state.arrows.append({"id": state.nextId, "ownerId": fighter.id, "x": fighter.x + dx * fighter.radius,
		"y": fighter.y + dy * fighter.radius, "vx": dx * balance.arrowSpeed, "vy": dy * balance.arrowSpeed,
		"damage": attack_damage(fighter), "expiresAt": state.time + balance.arrowLifetime})
	state.nextId += 1
	fighter.ammo -= 1
	if fighter.ammo == 0:
		fighter.weapon = "fists"
		arena_log(state, fighter.name + " 用盡三支箭，改以徒手戰鬥")

func advance_arrows(state: Dictionary, dt: float) -> void:
	var remaining: Array = []
	for arrow in state.arrows:
		var elapsed = minf(dt, maxf(0, arrow.expiresAt - (state.time - dt)))
		var end = {"x": arrow.x + arrow.vx * elapsed, "y": arrow.y + arrow.vy * elapsed}
		var first = null
		var first_time = INF
		for fighter in state.fighters:
			if fighter.hp <= 0 or fighter.id == arrow.ownerId:
				continue
			var t = swept_circle_time(arrow, end, fighter, fighter, fighter.radius + balance.arrowPadding)
			if t != null and t < first_time:
				first = fighter
				first_time = t
		if first != null:
			damage_fighter(state, first, arrow.damage, {"x": first.x - arrow.vx, "y": first.y - arrow.vy}, null, false, arrow.ownerId)
			continue
		arrow.x = end.x
		arrow.y = end.y
		if state.time < arrow.expiresAt and _within(arrow, arena_radius + balance.arrowBoundaryPadding):
			remaining.append(arrow)
	state.arrows = remaining

func hit(state: Dictionary, fighter: Dictionary) -> void:
	if fighter.hp <= 0:
		return
	var target = null
	for other in state.fighters:
		if other.id == fighter.get("targetId") and other.id != fighter.id and other.hp > 0:
			target = other
			break
	if target == null:
		return
	if fighter.weapon == "bow":
		fire_arrow(state, fighter)
		return
	if distance(fighter, target) > fighter.radius + target.radius + balance[fighter.weapon + "HitGap"]:
		return
	var club = fighter.weapon == "club"
	var connected = damage_fighter(state, target, attack_damage(fighter), fighter, fighter, club)
	if club and connected:
		fighter.durability = maxi(0, fighter.durability - 1)
		if fighter.durability == 0:
			fighter.weapon = "fists"
			arena_log(state, fighter.name + " 的木棍斷裂了")

func act(state: Dictionary, fighter: Dictionary, dt: float) -> void:
	if fighter.hp <= 0:
		advance_control(state, fighter)
		return
	sync_stamina(fighter, state.time)
	if state.time - fighter.lastAttack >= balance.recoveryAttackDelay:
		var recovery = balance.idleRecovery if state.time - fighter.lastMoved >= balance.recoveryIdleDelay else balance.movingRecovery
		fighter.stamina = minf(fighter.maxStamina, fighter.stamina + recovery * dt)
	if advance_control(state, fighter):
		return
	if fighter.pose == "attack" and state.time >= fighter.poseUntil:
		hit(state, fighter)
		if fighter.pose == "attack":
			fighter.pose = "idle"
	if fighter.pose in ["attack", "hit", "block", "parry"] and state.time < fighter.poseUntil:
		return
	fighter.pose = "idle"
	var target = null
	var nearest = INF
	for other in state.fighters:
		if other.id != fighter.id and other.hp > 0:
			var d = distance(fighter, other)
			if d < nearest:
				target = other
				nearest = d
	if target == null:
		return
	fighter.targetId = target.id
	var target_angle = atan2(target.y - fighter.y, target.x - fighter.x)
	var threat = target.pose == "attack" and target.get("targetId") == fighter.id and target.poseUntil - state.time <= balance.parryThreatWindow
	if (fighter.shield and threat and fighter.stamina >= balance.parryStamina and state.time >= fighter.nextParry
		and cos(target_angle - fighter.facing) >= balance.defendFacingDot and nearest <= fighter.radius + target.radius + balance.parryGap):
		fighter.parryUntil = state.time + balance.parryWindow
		fighter.nextParry = state.time + balance.parryCooldown
		fighter.pose = "parry"
		fighter.poseUntil = fighter.parryUntil
		return
	var destination: Dictionary = target
	var item_distance: float = balance.pickupPreference
	for item in state.items:
		if item.landed and not throw_profiles[item.weapon].disposable and call("can_equip", fighter, item.weapon):
			var d = distance(fighter, item)
			if d < item_distance:
				item_distance = d
				destination = item
	var dx: float = destination.x - fighter.x
	var dy: float = destination.y - fighter.y
	var angle = atan2(dy, dx)
	var delta = atan2(sin(angle - fighter.facing), cos(angle - fighter.facing))
	fighter.facing += clampf(delta, -dt * balance.turnRate, dt * balance.turnRate)
	var reach = balance.bowCenterReach if fighter.weapon == "bow" else fighter.radius + target.radius + balance[fighter.weapon + "StartGap"]
	if is_same(destination, target) and nearest <= reach:
		var cost = balance.get(fighter.weapon + "StaminaCost", balance.attackStamina)
		if state.time >= fighter.nextAttack and fighter.stamina >= cost and absf(delta) < balance.attackAngle:
			fighter.stamina -= cost
			fighter.lastAttack = state.time
			fighter.pose = "attack"
			fighter.poseUntil = state.time + balance[fighter.weapon + "Windup"]
			fighter.nextAttack = state.time + balance[fighter.weapon + "Cooldown"]
		return
	if fighter.stamina < balance.moveStamina or state.time < fighter.get("rootedUntil", -INF):
		return
	var speed = fighter.speed * (balance.hasteMultiplier if has_buff(fighter, "haste") else 1)
	var movement = minf(speed * dt, hypot2(dx, dy))
	fighter.x += cos(angle) * movement
	fighter.y += sin(angle) * movement
	fighter.pose = "walk"
	fighter.lastMoved = state.time

func separate_fighters(state: Dictionary) -> void:
	var alive: Array = state.fighters.filter(func(f): return f.hp > 0 and f.pose != "airborne")
	for iteration in range(3):
		for i in range(alive.size()):
			var a: Dictionary = alive[i]
			for j in range(i + 1, alive.size()):
				var b: Dictionary = alive[j]
				var d = distance(a, b)
				var minimum: float = a.radius + b.radius
				if d >= minimum:
					continue
				var angle = i * 2.4 if d < 0.00001 else atan2(b.y - a.y, b.x - a.x)
				var correction = (minimum - d) / 2 + 0.00001
				a.x -= cos(angle) * correction
				a.y -= sin(angle) * correction
				b.x += cos(angle) * correction
				b.y += sin(angle) * correction
		for fighter in alive:
			clamp_fighter(fighter)
