extends RefCounted

const STEP = 1.0 / 30.0
const EPSILON = 1e-12

var engine
var test


func _init(classic_engine, harness) -> void:
	engine = classic_engine
	test = harness


func tests() -> Array[Callable]:
	return [
		classic_duel_finishes, classic_melee_finishes, classic_seed_replay,
		classic_speed_equivalence, classic_pause, classic_regeneration,
		classic_cast, classic_basic_attack, classic_weapon_skill, classic_invalid_time,
		classic_potion_rejections, classic_potion_effects, classic_potion_caps,
		classic_projectile_delay, classic_projectile_pause, classic_projectile_dead_target,
		classic_projectile_draw,
	]


func classic_duel_finishes() -> bool:
	return _check_battles("duel", 6)


func classic_melee_finishes() -> bool:
	return _check_battles("melee", 12)


func _check_battles(mode: String, unit_count: int) -> bool:
	for seed_value in [1, 42, 20261029]:
		var state: Dictionary = engine.create_battle(mode, seed_value)
		var label: String = "%s seed %d" % [mode, seed_value]
		test.equal(state.units.size(), unit_count, label + " unit count")
		engine.toggle_battle(state)
		for second in range(180):
			if state.status == "finished":
				break
			_advance(state, 1.0)
			if not _check_board(state, "%s at second %d" % [label, second + 1]):
				return false
		test.equal(state.status, "finished", label + " finishes")
		var living_teams: Dictionary = {}
		for unit in state.units:
			if unit.hp > 0:
				living_teams[unit.team] = true
		test.equal(living_teams.size(), 1, label + " leaves one team standing")
		test.check(state.winner != null and living_teams.has(state.winner), label + " declares surviving team")
		var completed: Dictionary = state.duplicate(true)
		engine.toggle_battle(state)
		engine.advance_battle(state, 10.0)
		test.deep_equal(state, completed, label + " stays finished", EPSILON)
	return true


func _check_board(state: Dictionary, label: String) -> bool:
	var occupied: Dictionary = {}
	for unit in state.units:
		var name: String = "%s/%s" % [label, unit.id]
		test.check(floorf(unit.x) == unit.x and unit.x >= 0 and unit.x < 8, name + " legal x")
		test.check(floorf(unit.y) == unit.y and unit.y >= 0 and unit.y < 8, name + " legal y")
		test.check(unit.hp >= 0 and unit.hp <= unit.maxHp, name + " health bounds")
		test.check(unit.mana >= 0 and unit.mana <= unit.maxMana, name + " mana bounds")
		test.check(unit.stamina >= 0 and unit.stamina <= unit.maxStamina, name + " stamina bounds")
		if unit.hp > 0:
			var square: Vector2i = Vector2i(unit.x, unit.y)
			test.check(not occupied.has(square), name + " unique living occupant")
			occupied[square] = true
	test.check(state.events.size() <= 50, label + " event limit")
	return true


func classic_seed_replay() -> bool:
	var first: Dictionary = engine.create_battle("melee", 7)
	var second: Dictionary = engine.create_battle("melee", 7)
	var third: Dictionary = engine.create_battle("melee", 8)
	for state in [first, second, third]:
		engine.toggle_battle(state)
		_advance(state, 15.0)
	test.deep_equal(first, second, "matching seeds replay the entire state", EPSILON)
	test.check(first.events != third.events, "different seed changes the event sequence")
	return true


func classic_speed_equivalence() -> bool:
	var baseline: Dictionary = {}
	for speed in [0.25, 0.5, 1.0, 2.0, 3.0]:
		var state: Dictionary = engine.create_battle("melee")
		state.speed = speed
		engine.toggle_battle(state)
		_advance(state, 12.0 / speed)
		if baseline.is_empty():
			baseline = state
			continue
		for key in ["elapsed", "units", "events", "projectiles", "influence"]:
			test.deep_equal(state[key], baseline[key], "%s×/%s" % [speed, key], EPSILON)
	return true


func classic_pause() -> bool:
	var state: Dictionary = engine.create_battle("duel")
	var ready: Dictionary = state.duplicate(true)
	engine.advance_battle(state, 5.0)
	test.deep_equal(state, ready, "ready state stays frozen", EPSILON)
	engine.toggle_battle(state)
	_advance(state, 2.0)
	engine.toggle_battle(state)
	var paused: Dictionary = state.duplicate(true)
	engine.advance_battle(state, 50.0)
	test.deep_equal(state, paused, "paused state stays frozen", EPSILON)
	engine.toggle_battle(state)
	engine.advance_battle(state, 1.0)
	test.check(state.elapsed > paused.elapsed, "resuming advances game time")
	return true


func classic_regeneration() -> bool:
	var state: Dictionary = engine.create_battle("duel")
	for unit in state.units:
		unit.action = {"kind": "recover", "duration": 10.0, "remaining": 10.0}
	var subject: Dictionary = state.units[0]
	subject.hp -= 30
	subject.mana = 0
	subject.stamina = 0
	engine.toggle_battle(state)
	_advance(state, 2.0)
	test.equal(subject.hp, subject.maxHp - 30, "no natural healing")
	test.near(subject.mana, 4.0, "two seconds of mana regeneration")
	test.near(subject.stamina, 16.0, "two seconds of stamina regeneration")
	return true


func classic_cast() -> bool:
	var state: Dictionary = _pair("mage")
	var mage: Dictionary = state.units[0]
	var enemy: Dictionary = state.units[1]
	engine.advance_battle(state, STEP)
	test.equal(mage.action.kind, "cast", "starts casting")
	test.equal(mage.mana, mage.maxMana - 26, "spends mana at windup")
	test.equal(enemy.hp, enemy.maxHp, "windup does not hit")
	_advance(state, 1.0)
	test.equal(enemy.hp, enemy.maxHp, "casting does not hit")
	_advance(state, 0.3)
	test.equal(enemy.hp, enemy.maxHp, "launching does not hit")
	_check_single_projectile(state, "fireball")
	_advance(state, 0.3)
	test.check(enemy.hp < enemy.maxHp, "fireball hits after flight")
	test.equal(mage.action.kind, "recover", "mage enters recovery")
	test.equal(_event_count(state, "cast"), 1, "records cast damage")
	return true


func classic_basic_attack() -> bool:
	for role in ["mage", "guard"]:
		var state: Dictionary = _pair(role)
		var attacker: Dictionary = state.units[0]
		attacker.mana = 0
		attacker.stamina = 0
		engine.advance_battle(state, STEP)
		test.equal(attacker.action.kind, "attack", "%s falls back to attack" % role)
		_advance(state, 1.2)
		var enemy: Dictionary = state.units[1]
		test.check(enemy.hp < enemy.maxHp, "%s basic attack hits" % role)
	return true


func classic_weapon_skill() -> bool:
	var state: Dictionary = _pair("guard")
	engine.advance_battle(state, STEP)
	test.equal(state.units[0].action.kind, "power", "guard prepares weapon skill")
	test.equal(state.units[0].stamina, 40, "preparation spends 30 stamina")
	test.equal(state.units[1].hp, state.units[1].maxHp, "preparation does not hit")
	_advance(state, 1.0)
	test.equal(_event_count(state, "power"), 1, "prepared weapon skill hits")
	return true


func classic_invalid_time() -> bool:
	var state: Dictionary = engine.create_battle("duel")
	engine.toggle_battle(state)
	var before: Dictionary = state.duplicate(true)
	for delta in [-1.0, 0.0, INF, NAN]:
		engine.advance_battle(state, delta)
		test.deep_equal(state, before, "ignores elapsed time %s" % delta, EPSILON)
	return true


func classic_potion_rejections() -> bool:
	var state: Dictionary = engine.create_battle("duel")
	var ally: Dictionary = state.units[0]
	var enemy: Dictionary = state.units[3]
	engine.toggle_battle(state)
	_reject_potion(state, ally.id, "full health")
	_reject_potion(state, "missing", "missing target")
	enemy.hp -= 20
	_reject_potion(state, enemy.id, "injured enemy")
	ally.hp = 0
	_reject_potion(state, ally.id, "dead ally")
	ally.hp = 50
	engine.toggle_battle(state)
	_reject_potion(state, ally.id, "paused battle")
	engine.toggle_battle(state)
	state.influence = 34
	_reject_potion(state, ally.id, "insufficient influence")
	return true


func _reject_potion(state: Dictionary, target_id: String, label: String) -> void:
	var before: Dictionary = state.duplicate(true)
	test.equal(engine.use_cheat(state, target_id), false, label + " rejects potion")
	test.deep_equal(state, before, label + " preserves state", EPSILON)


func classic_potion_effects() -> bool:
	var state: Dictionary = engine.create_battle("duel")
	var ally: Dictionary = state.units[0]
	ally.hp = 50
	ally.stamina = 0
	engine.toggle_battle(state)
	test.equal(engine.use_cheat(state, ally.id), true, "injured ally accepts potion")
	test.equal(ally.hp, 78, "restores 28 health")
	test.equal(ally.stamina, 18, "restores 18 stamina")
	test.equal(state.influence, 65, "spends 35 influence")
	test.equal(state.cheatCount, 1, "counts potion use")
	test.equal(state.events.back().kind, "cheat", "logs potion use")
	_advance(state, 1.0)
	test.near(state.influence, 67.0, "regenerates two influence per second")
	return true


func classic_potion_caps() -> bool:
	var state: Dictionary = engine.create_battle("duel")
	var ally: Dictionary = state.units[0]
	ally.hp -= 3
	ally.stamina -= 4
	engine.toggle_battle(state)
	test.equal(engine.use_cheat(state, ally.id), true, "potion still succeeds near caps")
	test.equal(ally.hp, ally.maxHp, "caps health")
	test.equal(ally.stamina, ally.maxStamina, "caps stamina")
	return true


func classic_projectile_delay() -> bool:
	for role in ["ranger", "mage"]:
		var state: Dictionary = _pair(role)
		var enemy: Dictionary = state.units[1]
		state.units[0].mana = 0
		_advance(state, 1.1 if role == "ranger" else 0.8)
		_check_single_projectile(state, "arrow" if role == "ranger" else "bolt")
		test.equal(enemy.hp, enemy.maxHp, "%s flight has not landed" % role)
		_advance(state, 0.5)
		test.check(enemy.hp < enemy.maxHp, "%s projectile lands" % role)
	return true


func classic_projectile_pause() -> bool:
	var state: Dictionary = _pair("mage")
	var enemy: Dictionary = state.units[1]
	_advance(state, 1.3)
	_check_single_projectile(state, "fireball")
	engine.toggle_battle(state)
	var frozen: Dictionary = state.duplicate(true)
	engine.advance_battle(state, 10.0)
	test.deep_equal(state, frozen, "pause preserves the same flight", EPSILON)
	engine.toggle_battle(state)
	_advance(state, 0.1)
	test.equal(enemy.hp, enemy.maxHp, "resumed flight has not landed yet")
	_advance(state, 0.3)
	test.check(enemy.hp < enemy.maxHp, "resumed flight lands")
	test.check(state.projectiles.is_empty(), "arrived projectile leaves flight list")
	return true


func classic_projectile_dead_target() -> bool:
	var state: Dictionary = _pair("mage")
	_advance(state, 1.3)
	_check_single_projectile(state, "fireball")
	state.units[1].hp = 0
	var first_new_id: int = state.nextEventId
	_advance(state, 0.1)
	test.equal(state.status, "running", "awaits projectile even after target death")
	_advance(state, 0.3)
	test.equal(state.status, "finished", "settles after draining flight")
	test.check(state.projectiles.is_empty(), "discards arrived projectile")
	for event in state.events:
		if event.id >= first_new_id:
			test.check(event.kind != "cast" and event.kind != "death", "dead target receives no second hit")
	return true


func classic_projectile_draw() -> bool:
	var state: Dictionary = _pair("mage")
	var enemy: Dictionary = state.units[1]
	enemy.role = "mage"
	enemy.action = {"kind": "idle", "duration": 0.0, "remaining": 0.0}
	for unit in state.units:
		unit.hp = 1
	_advance(state, 1.3)
	test.equal(state.projectiles.size(), 2, "both mages launch before damage")
	for unit in state.units:
		test.equal(unit.hp, 1, "both mages alive in flight")
	_advance(state, 0.4)
	test.equal(state.status, "finished", "both projectiles settle")
	test.equal(state.winner, null, "dead caster's last projectile allows a draw")
	for unit in state.units:
		test.equal(unit.hp, 0, "both mages are dead")
	test.equal(_event_count(state, "death"), 2, "records both deaths")
	return true


func _advance(state: Dictionary, seconds: float) -> void:
	for _tick in range(roundi(seconds * 30.0)):
		engine.advance_battle(state, STEP)


func _pair(role: String) -> Dictionary:
	var state: Dictionary = engine.create_battle("duel")
	var attacker: Dictionary = {}
	for unit in state.units:
		if unit.team == 0 and unit.role == role:
			attacker = unit
			break
	var enemy: Dictionary = state.units[3]
	state.units = [attacker, enemy]
	attacker.x = 3
	attacker.y = 3
	enemy.x = 4
	enemy.y = 3
	enemy.action = {"kind": "recover", "duration": 100.0, "remaining": 100.0}
	engine.toggle_battle(state)
	return state


func _check_single_projectile(state: Dictionary, kind: String) -> void:
	test.equal(state.projectiles.size(), 1, "one %s in flight" % kind)
	if not state.projectiles.is_empty():
		test.equal(state.projectiles[0].kind, kind, "projectile kind")


func _event_count(state: Dictionary, kind: String) -> int:
	var count: int = 0
	for event in state.events:
		if event.kind == kind:
			count += 1
	return count
