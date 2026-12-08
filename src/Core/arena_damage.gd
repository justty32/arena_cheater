extends "res://src/Core/arena_shared.gd"

func arena_log(state: Dictionary, message: String) -> void:
	state.logs.push_front(message)
	if state.logs.size() > 10:
		state.logs.resize(10)

func effect(state: Dictionary, point: Dictionary, text: String, color: String, kind: String = "hit") -> void:
	state.effects.append({"id": state.nextId, "x": point.x, "y": point.y, "text": text, "color": color, "at": state.time, "kind": kind})
	state.nextId += 1

func has_buff(fighter: Dictionary, kind: String) -> bool:
	return fighter.buffs.any(func(buff): return buff.kind == kind)

func clamp_fighter(fighter: Dictionary) -> void:
	var radius = hypot2(fighter.x, fighter.y)
	var limit = arena_radius - fighter.radius
	if radius > limit:
		fighter.x *= limit / radius
		fighter.y *= limit / radius

func sync_stamina(fighter: Dictionary, time: float) -> void:
	fighter.buffs = fighter.buffs.filter(func(buff): return buff.until > time)
	fighter.maxStamina = fighter.baseMaxStamina * (balance.weaknessStamina if has_buff(fighter, "weakness") else 1.0)
	fighter.stamina = minf(fighter.stamina, fighter.maxStamina)

func apply_dung_status(state: Dictionary, target: Dictionary) -> void:
	var until: float = state.time + balance.dungDuration
	var previous = target.get("dungDamage")
	var next_tick: float = state.time + balance.dungInterval
	if previous != null and state.time <= previous.until + DUNG_TICK_EPSILON:
		next_tick = previous.nextTickAt
	target.dungDamage = {"nextTickAt": next_tick, "until": until}
	var weakness_until = until
	for buff in target.buffs:
		if buff.kind == "weakness":
			weakness_until = maxf(weakness_until, buff.until)
	target.buffs = target.buffs.filter(func(buff): return buff.kind != "weakness")
	target.buffs.append({"kind": "weakness", "until": weakness_until})
	sync_stamina(target, state.time)

func advance_dung_damage(state: Dictionary) -> void:
	for target in state.fighters:
		var damage = target.get("dungDamage")
		if damage == null or target.hp <= 0:
			continue
		while target.hp > 0 and damage.nextTickAt <= minf(state.time, damage.until) + DUNG_TICK_EPSILON:
			damage.nextTickAt += balance.dungInterval
			apply_health_damage(state, target, balance.dungDamage)
			effect(state, target, "−" + format_hp(balance.dungDamage), "#ad907a")
		if target.hp > 0 and damage.until - state.time <= DUNG_TICK_EPSILON:
			target.erase("dungDamage")
			sync_stamina(target, maxf(state.time, damage.until))

func attack_damage(fighter: Dictionary) -> float:
	var damage: float = fighter.attack
	if fighter.weapon not in ["fists", "shield"]:
		damage += balance[fighter.weapon + "Bonus"]
	if fighter.species == "elephant" and fighter.weapon == "club":
		damage += balance.elephantClubBonus
	if has_buff(fighter, "fury"):
		damage += balance.furyBonus
	if has_buff(fighter, "weakness"):
		damage *= balance.weaknessAttack
	if has_buff(fighter, "bloodlust"):
		damage += balance.bloodlustDamage
	return damage

func launch_fighter(state: Dictionary, target: Dictionary, origin: Dictionary) -> void:
	var angle = atan2(target.y - origin.y, target.x - origin.x)
	var landing = {"x": target.x + cos(angle) * balance.knockbackDistance, "y": target.y + sin(angle) * balance.knockbackDistance, "radius": target.radius}
	clamp_fighter(landing)
	target.knockback = {"fromX": target.x, "fromY": target.y, "toX": landing.x, "toY": landing.y, "start": state.time, "until": state.time + balance.airborneDuration}
	target.pose = "airborne"
	target.poseUntil = target.knockback.until

func damage_fighter(state: Dictionary, target: Dictionary, raw_damage: float, origin: Dictionary, attacker = null, knockback: bool = false, source_fighter_id = null) -> bool:
	if target.hp <= 0:
		return false
	if source_fighter_id == null and attacker != null:
		source_fighter_id = attacker.id
	var facing_dot = cos(atan2(origin.y - target.y, origin.x - target.x) - target.facing)
	var can_defend = target.shield and facing_dot >= balance.defendFacingDot and target.pose not in ["airborne", "fallen", "rising", "dead"]
	if can_defend and target.parryUntil > state.time and target.stamina >= balance.parryStamina:
		target.stamina -= balance.parryStamina
		target.lastAttack = state.time
		target.pose = "parry"
		target.poseUntil = state.time + balance.parryWindow
		target.parryUntil = 0
		if attacker != null and attacker.hp > 0:
			attacker.pose = "hit"
			attacker.poseUntil = state.time + balance.parryRecoil
			attacker.nextAttack = maxf(attacker.nextAttack, attacker.poseUntil)
		effect(state, target, "招架", "#e7d29c")
		return false
	var damage = raw_damage * (balance.backMultiplier if facing_dot < balance.backFacingDot else 1.0)
	var blocked: bool = can_defend and target.stamina >= balance.blockStamina
	if blocked:
		target.stamina -= balance.blockStamina
		target.lastAttack = state.time
		damage *= balance.blockMultiplier
	damage = maxf(0.01, hundredths(damage)) if damage > 0 else 0.0
	apply_health_damage(state, target, damage, source_fighter_id)
	var shield_broken = blocked and attacker != null and attacker.weapon == "hatchet"
	if shield_broken:
		target.shield = false
		target.parryUntil = 0
		arena_log(state, target.name + " 的盾牌被短斧打碎了")
	var label = "破盾 " if shield_broken else ("格擋 " if blocked else "")
	effect(state, target, label + "−" + format_hp(damage), "#e7d29c" if blocked else "#f0a393")
	if target.hp > 0:
		if knockback:
			launch_fighter(state, target, origin)
		elif blocked:
			target.pose = "block"
			target.poseUntil = state.time + balance.blockPause
		elif target.pose not in ["attack", "airborne", "fallen", "rising"]:
			target.pose = "hit"
			target.poseUntil = state.time + balance.hitPause
	return true

func apply_health_damage(state: Dictionary, target: Dictionary, damage: float, source_fighter_id = null) -> void:
	if target.hp <= 0:
		return
	target.hp = maxf(0, hundredths(target.hp - damage))
	if target.hp != 0:
		return
	target.pose = "dead"
	target.poseUntil = INF
	for key in ["knockback", "dungDamage", "rootedUntil"]:
		target.erase(key)
	arena_log(state, target.name + " 倒下了")
	var killer = null
	for fighter in state.fighters:
		if fighter.id == source_fighter_id and fighter.id != target.id:
			killer = fighter
			break
	if killer != null and killer.hp > 0 and killer.species == "wolf":
		killer.buffs = killer.buffs.filter(func(buff): return buff.kind != "fury")
		killer.buffs.append({"kind": "fury", "until": state.time + balance.furyDuration})
		effect(state, killer, "擊殺狂熱", "#df776a", "spell")
	if source_fighter_id == state.supportedId and source_fighter_id != target.id:
		var stones: int = balance.killReward
		draw_stones(state, stones)
		state.supportKillRewardStones += stones
		arena_log(state, "支持的鬥士%s擊殺，獲得 %d 顆魔法石" % [killer.name if killer != null else source_fighter_id, stones])
	elif killer != null:
		for actor in state.get("opponents", []):
			if actor.supportedId == killer.id:
				actor.nextId = state.nextId
				draw_stones(actor, balance.killReward)
				state.nextId = actor.nextId
				actor.supportKillRewardStones += int(balance.killReward)
				arena_log(state, "%s支持的%s擊殺，獲得 %d 顆魔法石" % [actor.name, killer.name, int(balance.killReward)])
				break

func advance_control(state: Dictionary, fighter: Dictionary) -> bool:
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
			clamp_fighter(fighter)
		if state.time >= fighter.poseUntil:
			fighter.erase("knockback")
			fighter.pose = "fallen"
			fighter.poseUntil += balance.fallenDuration
		if fighter.pose == "airborne":
			return true
	if fighter.pose == "fallen":
		if state.time >= fighter.poseUntil:
			fighter.pose = "rising"
			fighter.poseUntil += balance.risingDuration
		if fighter.pose == "fallen":
			return true
	if fighter.pose == "rising":
		if state.time < fighter.poseUntil:
			return true
		fighter.pose = "idle"
	return false
