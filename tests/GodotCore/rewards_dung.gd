extends RefCounted

var engine
var test


func _init(core, harness) -> void:
	engine = core
	test = harness


func tests() -> Array[Callable]:
	return [
		unsupported_kills_grant_no_stones, support_rewards_are_separate_from_spell_payment,
		wizard_throw_grants_neither_reward_nor_fury, dead_wolf_arrow_grants_no_fury,
		dung_impact_and_timed_weakness, dung_refresh_preserves_cadence_and_longer_weakness,
	]


func unsupported_kills_grant_no_stones() -> bool:
	var state: Dictionary = _reward_round()
	var attacker: Dictionary = state.fighters[1]
	var melee_target: Dictionary = state.fighters[2]
	var arrow_target: Dictionary = state.fighters[3]
	var original_stones: Array = state.stones.duplicate(true)
	melee_target.hp = 1
	engine.damage_fighter(state, melee_target, 20.0, attacker, attacker)
	test.equal(melee_target.hp, 0, "unsupported melee kills")
	test.deep_equal(state.stones, original_stones, "unsupported melee leaves stones unchanged")
	_shoot_final_arrow(state, attacker, arrow_target)
	test.equal(arrow_target.hp, 0, "unsupported arrow kills")
	test.deep_equal(state.stones, original_stones, "unsupported arrow leaves stones unchanged")
	test.equal(state.supportKillRewardStones, 0, "neither kill earns support rewards")
	return true


func support_rewards_are_separate_from_spell_payment() -> bool:
	var state: Dictionary = _reward_round()
	var supporter: Dictionary = state.fighters[0]
	var melee_target: Dictionary = state.fighters[1]
	var spell_target: Dictionary = state.fighters[2]
	var arrow_target: Dictionary = state.fighters[3]
	test.equal(state.supportKillRewardStones, 0, "starts with zero rewards")
	melee_target.hp = 1
	engine.damage_fighter(state, melee_target, 20.0, supporter, supporter)
	test.equal(melee_target.hp, 0, "supported melee kills")
	test.equal(state.stones.size(), 6, "supported kill adds three stones")
	test.equal(state.supportKillRewardStones, 3, "records three reward stones")
	test.check(str(state.logs[0]).contains("獲得 3 顆魔法石"), "logs the kill reward")
	engine.damage_fighter(state, melee_target, 20.0, supporter, supporter)
	test.equal(state.stones.size(), 6, "no duplicate reward for hitting the dead")
	test.equal(state.supportKillRewardStones, 3, "counter also stays unchanged")

	spell_target.hp = 1
	var payment: int = state.stones[0].id
	test.check(engine.play_card(state, state.hand[0].id, {"fighterId": spell_target.id}, [payment]), "cast lightning")
	test.equal(spell_target.hp, 0, "lightning kills")
	test.check(not state.stones.any(func(stone): return stone.id == payment), "spell consumes selected stone")
	test.equal(state.stones.size(), 7, "spell draws two stones with no kill bonus")
	test.equal(state.supportKillRewardStones, 3, "spell leaves kill rewards unchanged")

	supporter.hp = 0
	_shoot_final_arrow(state, supporter, arrow_target)
	test.equal(arrow_target.hp, 0, "dead supporter's arrow still kills")
	test.equal(state.stones.size(), 10, "final supported arrow earns three more stones")
	test.equal(state.supportKillRewardStones, 6, "kill rewards accumulate across damage sources")
	test.equal(engine.create_arena(state.seed + 1).supportKillRewardStones, 0, "next round resets reward counter")
	return true


func wizard_throw_grants_neither_reward_nor_fury() -> bool:
	var state: Dictionary = _stationary_round()
	var wolf: Dictionary = state.fighters[0]
	var target: Dictionary = state.fighters[1]
	state.fighters = [wolf, target]
	target.x = 0
	target.y = 0
	target.hp = 1
	var original_stones: Array = state.stones.duplicate(true)
	state.items = [_flight(900, "pot", -2.0, 0.0, 2.0, 0.0, 0.0)]
	state.time = 1.0
	engine.advance_items(state)
	test.equal(target.hp, 0, "wizard's pot kills")
	test.equal(wolf.buffs, [], "wizard throw grants no wolf fury")
	test.deep_equal(state.stones, original_stones, "wizard throw leaves stones unchanged")
	test.equal(state.supportKillRewardStones, 0, "wizard throw earns no support rewards")
	return true


func dead_wolf_arrow_grants_no_fury() -> bool:
	var state: Dictionary = _stationary_round()
	var wolf: Dictionary = state.fighters[0]
	var target: Dictionary = state.fighters[1]
	wolf.hp = 0
	_shoot_final_arrow(state, wolf, target)
	test.equal(target.hp, 0, "wolf's last arrow kills")
	test.equal(wolf.hp, 0, "wolf remains dead")
	test.equal(wolf.buffs, [], "dead wolf cannot gain fury")
	return true


func dung_impact_and_timed_weakness() -> bool:
	var state: Dictionary = _dung_round()
	var target: Dictionary = state.fighters[0]
	var other: Dictionary = state.fighters[1]
	target.shield = true
	target.facing = PI / 2.0
	target.parryUntil = 2.0
	target.pose = "hit"
	target.poseUntil = 2.0
	other.buffs = [{"kind": "weakness", "until": 7}]
	var health: float = target.hp
	var other_health: float = other.hp
	var base_damage: float = engine.attack_damage(target)
	test.check(engine.play_card(state, 900, {"x": 0, "y": 3}, [910]), "throws dung")
	engine.advance_arena(state, 0.75)
	test.near(target.hp, health - 1.0, "initial impact ignores shield")
	test.equal(target.parryUntil, 2.0, "impact does not consume parry")
	test.equal(target.shield, true, "shield is retained")
	test.near(target.maxStamina, target.baseMaxStamina * 0.6, "weakness reduces stamina cap")
	test.near(engine.attack_damage(target), base_damage * 0.55, "weakness reduces attack")
	test.equal(state.items, [], "dung is removed after impact")
	engine.advance_arena(state, 0.65)
	test.near(target.hp, health - 1.0, "first periodic tick is still pending")

	engine.toggle_arena(state)
	var paused: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 4.0)
	test.deep_equal(state, paused, "manual pause freezes dung and weakness")
	engine.toggle_arena(state)
	test.check(engine.play_card(state, 902, {}, [912]), "opens deliberation")
	var offer: Variant = state.get("pendingDeliberation")
	var selecting: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 4.0)
	test.deep_equal(state, selecting, "deliberation freezes the same effects")
	test.check(engine.choose_deliberation(state, offer, 0), "choosing a card resumes battle")

	var fast: Dictionary = state.duplicate(true)
	fast.speed = 2
	engine.advance_arena(state, 4.1)
	engine.advance_arena(fast, 2.05)
	test.near(fast.fighters[0].hp, target.hp, "double speed yields the same tick damage")
	test.near(fast.time, state.time, "equal game time at double speed")
	test.near(target.hp, health - 5.0, "four periodic ticks plus impact")
	target.stamina = 2
	target.lastAttack = state.time
	engine.advance_arena(state, 0.3)
	test.near(target.hp, health - 6.0, "fifth periodic tick lands")
	test.check(not engine.has_buff(target, "weakness"), "dung weakness expires")
	test.equal(target.maxStamina, target.baseMaxStamina, "restores stamina cap")
	test.near(engine.attack_damage(target), base_damage, "restores attack power")
	test.equal(target.stamina, 2, "expiry does not refill stamina")
	engine.advance_arena(state, 2.0)
	test.near(target.hp, health - 6.0, "no sixth periodic tick")
	test.near(other.hp, other_health, "other fighter takes no dung damage")
	return true


func dung_refresh_preserves_cadence_and_longer_weakness() -> bool:
	var state: Dictionary = _dung_round()
	var target: Dictionary = state.fighters[0]
	var health: float = target.hp
	var ordinary_weakness: Dictionary = {"kind": "weakness", "until": 15}
	target.buffs = [ordinary_weakness.duplicate()]
	_impact_now(state, target)
	test.near(target.hp, health - 1.0, "first direct impact")
	engine.advance_arena(state, 2.4)
	test.near(target.hp, health - 3.0, "two periodic ticks")
	_impact_now(state, target)
	test.near(target.hp, health - 4.0, "refresh adds one direct damage")
	engine.advance_arena(state, 4.6)
	test.near(state.time, 7.0, "reaches original tick cadence at second seven")
	test.near(target.hp, health - 9.0, "refreshed status kept all five scheduled ticks")
	_check_weakness_deadline(target, ordinary_weakness.until, "longer ordinary weakness survives refresh")

	var last_survivor: Dictionary = state.duplicate(true)
	last_survivor.fighters[1].hp = 0
	engine.advance_arena(last_survivor, 1.0 / 30.0)
	test.equal(last_survivor.status, "finished", "spent periodic ticks do not delay settlement")
	test.equal(last_survivor.get("winnerId"), target.id, "remaining fighter wins")
	test.near(last_survivor.fighters[0].hp, target.hp, "settlement adds no phantom tick")

	engine.advance_arena(state, 0.1)
	_impact_now(state, target)
	test.near(target.hp, health - 10.0, "another direct hit after the last scheduled tick")
	engine.advance_arena(state, 0.8)
	test.near(target.hp, health - 10.0, "still awaiting the next cadence boundary")
	engine.advance_arena(state, 0.1)
	test.near(state.time, 8.0, "reaches next cadence boundary")
	test.near(target.hp, health - 11.0, "refresh resumes cadence at second eight")
	engine.advance_arena(state, 4.2)
	test.near(target.hp, health - 15.0, "remaining four periodic ticks")
	_check_weakness_deadline(target, ordinary_weakness.until, "ordinary weakness still has its original end")
	test.near(target.maxStamina, target.baseMaxStamina * 0.6, "ordinary weakness still reduces stamina cap")
	engine.advance_arena(state, 3.0)
	test.near(target.hp, health - 15.0, "no ticks after dung expires")
	test.check(not engine.has_buff(target, "weakness"), "ordinary weakness expires at its own deadline")
	return true


func _check_weakness_deadline(target: Dictionary, expected_until: float, label: String) -> void:
	for buff in target.buffs:
		var deadline: Variant = buff.get("until")
		if buff.size() == 2 and buff.get("kind") == "weakness" and (
			deadline is int or deadline is float
		) and float(deadline) == expected_until:
			return
	test.check(false, "%s: expected weakness until %s, got %s" % [label, expected_until, str(target.buffs)])


func _reward_round() -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	state.hand = [{"id": state.nextId, "cardId": "lightning"}]
	state.nextId += 1
	state.stones = []
	for color in ["red", "blue", "green"]:
		state.stones.append({"id": state.nextId, "color": color})
		state.nextId += 1
	return state


func _stationary_round() -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	for fighter in state.fighters:
		fighter.x = 6
		fighter.y = 3
		fighter.speed = 0
		fighter.nextAttack = INF
	return state


func _dung_round() -> Dictionary:
	var state: Dictionary = _stationary_round()
	var target: Dictionary = state.fighters[0]
	var other: Dictionary = state.fighters[1]
	state.fighters = [target, other]
	target.x = 0
	target.y = 4
	other.x = -6
	other.y = 3
	state.hand = [{"id": 900, "cardId": "dung"}, {"id": 901, "cardId": "dung"}, {"id": 902, "cardId": "deliberate"}]
	state.stones = [{"id": 910, "color": "black"}, {"id": 911, "color": "black"}, {"id": 912, "color": "blue"}]
	return state


func _shoot_final_arrow(state: Dictionary, attacker: Dictionary, target: Dictionary) -> void:
	state.fighters = [attacker, target]
	target.hp = 1
	target.x = 1
	target.y = 0
	state.arrows = [{
		"id": state.nextId, "ownerId": attacker.id, "x": 0, "y": 0,
		"vx": 12, "vy": 0, "damage": 10, "expiresAt": 2,
	}]
	state.nextId += 1
	engine.advance_arrows(state, 0.2)


func _impact_now(state: Dictionary, target: Dictionary) -> void:
	state.items.append(_flight(state.nextId, "dung", target.x, target.y, target.x, target.y, state.time))
	state.nextId += 1
	engine.advance_items(state)


func _flight(id: int, weapon: String, from_x: float, from_y: float, to_x: float, to_y: float, start: float) -> Dictionary:
	return {
		"id": id, "weapon": weapon, "x": from_x, "y": from_y,
		"fromX": from_x, "fromY": from_y, "toX": to_x, "toY": to_y,
		"launched": start, "landsAt": start + 1.0, "landed": false,
	}
