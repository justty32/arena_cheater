extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Status = preload("res://src/sim/arena/rules/status.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Stones = preload("res://src/sim/arena/rules/stones.gd")

static func advance_dung_damage(ctx: Config, state: Dictionary) -> void:
	for target in state.fighters:
		var damage = target.get("dungDamage")
		if damage == null or target.hp <= 0:
			continue
		while target.hp > 0 and damage.nextTickAt <= minf(state.time, damage.until) + Status.DUNG_TICK_EPSILON:
			damage.nextTickAt += ctx.balance.dungInterval
			apply_health_damage(ctx, state, target, ctx.balance.dungDamage)
			Feedback.effect(state, target, "−" + Feedback.format_hp(ctx.balance.dungDamage), "#ad907a")
		if target.hp > 0 and damage.until - state.time <= Status.DUNG_TICK_EPSILON:
			target.erase("dungDamage")
			Status.sync_stamina(ctx, target, maxf(state.time, damage.until))

static func attack_damage(ctx: Config, fighter: Dictionary) -> float:
	var damage: float = fighter.attack
	if fighter.weapon not in ["fists", "shield"]:
		damage += ctx.balance[fighter.weapon + "Bonus"]
	if fighter.species == "elephant" and fighter.weapon == "club":
		damage += ctx.balance.elephantClubBonus
	if Status.has_buff(fighter, "fury"):
		damage += ctx.balance.furyBonus
	if Status.has_buff(fighter, "weakness"):
		damage *= ctx.balance.weaknessAttack
	if Status.has_buff(fighter, "bloodlust"):
		damage += ctx.balance.bloodlustDamage
	return damage

static func launch_fighter(ctx: Config, state: Dictionary, target: Dictionary, origin: Dictionary) -> void:
	var angle = atan2(target.y - origin.y, target.x - origin.x)
	var landing = {"x": target.x + cos(angle) * ctx.balance.knockbackDistance, "y": target.y + sin(angle) * ctx.balance.knockbackDistance, "radius": target.radius}
	Geometry.clamp_fighter(ctx, landing)
	target.knockback = {"fromX": target.x, "fromY": target.y, "toX": landing.x, "toY": landing.y, "start": state.time, "until": state.time + ctx.balance.airborneDuration}
	target.pose = "airborne"
	target.poseUntil = target.knockback.until

static func damage_fighter(ctx: Config, state: Dictionary, target: Dictionary, raw_damage: float, origin: Dictionary, attacker = null, knockback: bool = false, source_fighter_id = null) -> bool:
	if target.hp <= 0:
		return false
	if source_fighter_id == null and attacker != null:
		source_fighter_id = attacker.id
	var facing_dot = cos(atan2(origin.y - target.y, origin.x - target.x) - target.facing)
	var can_defend = target.shield and facing_dot >= ctx.balance.defendFacingDot and target.pose not in ["airborne", "fallen", "rising", "dead"]
	if can_defend and target.parryUntil > state.time and target.stamina >= ctx.balance.parryStamina:
		target.stamina -= ctx.balance.parryStamina
		target.lastAttack = state.time
		target.pose = "parry"
		target.poseUntil = state.time + ctx.balance.parryWindow
		target.parryUntil = 0
		if attacker != null and attacker.hp > 0:
			attacker.pose = "hit"
			attacker.poseUntil = state.time + ctx.balance.parryRecoil
			attacker.nextAttack = maxf(attacker.nextAttack, attacker.poseUntil)
		Feedback.effect(state, target, "招架", "#e7d29c")
		return false
	var damage = raw_damage * (ctx.balance.backMultiplier if facing_dot < ctx.balance.backFacingDot else 1.0)
	var blocked: bool = can_defend and target.stamina >= ctx.balance.blockStamina
	if blocked:
		target.stamina -= ctx.balance.blockStamina
		target.lastAttack = state.time
		damage *= ctx.balance.blockMultiplier
	damage = maxf(0.01, Feedback.hundredths(damage)) if damage > 0 else 0.0
	apply_health_damage(ctx, state, target, damage, source_fighter_id)
	var shield_broken = blocked and attacker != null and attacker.weapon == "hatchet"
	if shield_broken:
		target.shield = false
		target.parryUntil = 0
		Feedback.arena_log(state, target.name + " 的盾牌被短斧打碎了")
	var label = "破盾 " if shield_broken else ("格擋 " if blocked else "")
	Feedback.effect(state, target, label + "−" + Feedback.format_hp(damage), "#e7d29c" if blocked else "#f0a393")
	if target.hp > 0:
		if knockback:
			launch_fighter(ctx, state, target, origin)
		elif blocked:
			target.pose = "block"
			target.poseUntil = state.time + ctx.balance.blockPause
		elif target.pose not in ["attack", "airborne", "fallen", "rising"]:
			target.pose = "hit"
			target.poseUntil = state.time + ctx.balance.hitPause
	return true

static func apply_health_damage(ctx: Config, state: Dictionary, target: Dictionary, damage: float, source_fighter_id = null) -> void:
	if target.hp <= 0:
		return
	target.hp = maxf(0, Feedback.hundredths(target.hp - damage))
	if target.hp != 0:
		return
	target.pose = "dead"
	target.poseUntil = INF
	for key in ["knockback", "dungDamage", "rootedUntil"]:
		target.erase(key)
	Feedback.arena_log(state, target.name + " 倒下了")
	var killer = null
	for fighter in state.fighters:
		if fighter.id == source_fighter_id and fighter.id != target.id:
			killer = fighter
			break
	if killer != null and killer.hp > 0 and killer.species == "wolf":
		killer.buffs = killer.buffs.filter(func(buff): return buff.kind != "fury")
		killer.buffs.append({"kind": "fury", "until": state.time + ctx.balance.furyDuration})
		Feedback.effect(state, killer, "擊殺狂熱", "#df776a", "spell")
	if source_fighter_id == state.supportedId and source_fighter_id != target.id:
		var stones: int = ctx.balance.killReward
		Stones.draw_stones(state, stones)
		state.supportKillRewardStones += stones
		Feedback.arena_log(state, "支持的鬥士%s擊殺，獲得 %d 顆魔法石" % [killer.name if killer != null else source_fighter_id, stones])
	elif killer != null:
		for actor in state.get("opponents", []):
			if actor.supportedId == killer.id:
				actor.nextId = state.nextId
				Stones.draw_stones(actor, ctx.balance.killReward)
				state.nextId = actor.nextId
				actor.supportKillRewardStones += int(ctx.balance.killReward)
				Feedback.arena_log(state, "%s支持的%s擊殺，獲得 %d 顆魔法石" % [actor.name, killer.name, int(ctx.balance.killReward)])
				break
