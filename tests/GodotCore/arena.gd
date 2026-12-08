extends RefCounted

const DT: float = 1.0 / 30.0
var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [seed_speed_and_pause, hp_ratio_and_last_survivor, timeout_drains_arrow_and_dung,
		trap_arming_radius_and_expiry, trap_swept_order_and_root_refresh, trap_eligible_fighters, trap_pause_and_settlement,
		root_allows_turning_combat_and_separation, damage_rewards]

func _pair() -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	state.fighters = state.fighters.slice(0, 2)
	state.fighters[0].merge({"x": 0.0, "y": 0.0, "facing": 0.0, "nextAttack": 0.0, "lastAttack": 0.0}, true)
	state.fighters[1].merge({"x": 1.0, "y": 0.0, "facing": PI}, true)
	state.fighters[0].targetId = state.fighters[1].id
	return state

func seed_speed_and_pause() -> bool:
	for seed in [42.75, -1.75, NAN, INF, -INF, 4294967296.0]:
		var raw: Dictionary = engine.create_arena(seed)
		var normalized: int = int(seed) & 0xffffffff if is_finite(seed) else 0
		var expected: Dictionary = engine.create_arena(normalized)
		test.check(is_nan(raw.seed) if is_nan(seed) else raw.seed == seed, "preserve original seed")
		for key in ["fighters", "randomState", "deck", "hand", "stones"]:
			test.equal(raw[key], expected[key], "entry and resource streams use uint32: " + key)
	var a: Dictionary = engine.create_arena(42)
	var b: Dictionary = engine.create_arena(42)
	test.equal(a, b, "same seed")
	test.check(a.fighters != engine.create_arena(2026).fighters, "different entry seed")
	test.equal(a.fighters.size(), 7, "seven fighters")
	var ids: Dictionary = {}
	for fighter in a.fighters:
		ids[fighter.id] = true
		test.check(sqrt(fighter.x * fighter.x + fighter.y * fighter.y) + fighter.radius <= engine.arena_radius, "within arena")
	test.equal(ids.size(), 7, "distinct fighters")
	engine.toggle_arena(a)
	engine.toggle_arena(b)
	b.speed = 2.0
	engine.advance_arena(a, 6.0)
	engine.advance_arena(b, 3.0)
	b.speed = 1.0
	test.equal(a, b, "equivalent simulation time")
	var before: Dictionary = a.duplicate(true)
	for seconds in [0.0, -1.0, INF, NAN]:
		engine.advance_arena(a, seconds)
	test.equal(a, before, "invalid time is ignored")
	engine.toggle_arena(a)
	a.items = [{"id": 900, "weapon": "stone", "x": 0.0, "y": 0.0, "fromX": 0.0, "fromY": 0.0,
		"toX": 2.0, "toY": 0.0, "launched": a.time, "landsAt": a.time + 1.0, "landed": false}]
	before = a.duplicate(true)
	engine.advance_arena(a, 5.0)
	test.equal(a, before, "pause freezes flights, combat and resources")
	engine.toggle_arena(a)
	engine.advance_arena(a, engine.balance.matchDuration + engine.balance.dungDuration + 1.0)
	test.equal(a.status, "finished", "round settles")
	return true

func _timeout() -> Dictionary:
	var state = _pair()
	state.status = "running"
	state.time = engine.balance.matchDuration - DT / 2.0
	for index in range(2):
		state.fighters[index].merge({"x": index * 4.0, "speed": 0.0, "nextAttack": INF, "hp": 50.0, "maxHp": 100.0}, true)
	return state

func hp_ratio_and_last_survivor() -> bool:
	for scenario in [[60.0, 75.0, 150.0, 0], [50.0, 75.0, 150.0, -1], [50.0, 50.01, 100.0, 1]]:
		var state = _timeout()
		state.fighters[0].hp = scenario[0]
		state.fighters[1].hp = scenario[1]
		state.fighters[1].maxHp = scenario[2]
		var stones: Array = state.stones.duplicate(true)
		engine.advance_arena(state, DT)
		var winner = null if scenario[3] < 0 else state.fighters[scenario[3]].id
		test.equal(state.get("winnerId"), winner, "ratio ranking " + str(scenario))
		test.equal(state.resultReason, "draw" if winner == null else "hp-ratio", "timeout reason")
		test.equal(state.stones, stones, "no kill rewards from adjudication")
		test.equal(state.fighters[1].hp, scenario[1], "adjudication does not deal damage")
	for survivors in [0, 1]:
		var state = _timeout()
		state.time = 1.0
		for index in range(2):
			state.fighters[index].hp = 1.0 if index < survivors else 0.0
		engine.advance_arena(state, DT)
		test.equal(state.resultReason, "draw" if survivors == 0 else "last-survivor", "natural resolution")
		test.equal(state.get("winnerId"), null if survivors == 0 else state.fighters[0].id, "natural winner")
	return true

func timeout_drains_arrow_and_dung() -> bool:
	var state = _timeout()
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	a.hp = 50.01
	state.arrows = [{"id": 900, "ownerId": b.id, "x": 3.0, "y": 0.0, "vx": -12.0,
		"vy": 0.0, "damage": 1.0, "expiresAt": state.time + 1.0}]
	engine.advance_arena(state, DT)
	test.equal(state.status, "running", "arrow delays settlement")
	engine.advance_arena(state, 1.0)
	test.equal(state.get("winnerId"), b.id, "arrow changes ratio leader")
	test.equal(state.status, "finished", "settles after arrow")
	state = _timeout()
	a = state.fighters[0]
	b = state.fighters[1]
	a.hp = 55.0
	state.items = [{"id": 900, "weapon": "dung", "x": a.x, "y": a.y, "fromX": a.x, "fromY": a.y,
		"toX": a.x, "toY": a.y, "launched": state.time, "landsAt": state.time + 1.0, "landed": false}]
	engine.advance_arena(state, DT)
	test.equal(state.status, "running", "dung hit delays settlement")
	test.near(a.hp, 55.0 - engine.balance.throwDungDamage, "initial dung impact")
	engine.advance_arena(state, engine.balance.dungDuration - 0.1)
	test.equal(state.status, "running", "wait for final tick")
	engine.advance_arena(state, 0.2)
	test.equal(state.status, "finished", "settles after final tick")
	test.equal(state.get("winnerId"), b.id, "dung ticks change leader")
	return true

func _trap(kind: String = "bear-trap") -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	for index in range(state.fighters.size()):
		state.fighters[index].merge({"x": 4.0, "y": index * 0.2, "speed": 0.0}, true)
	engine.place_trap(state, {"x": 0.0, "y": 0.0}, kind)
	return state

func _resolve_trap(state: Dictionary, until: float, moves: Array = []) -> void:
	var start: float = state.time
	state.time = until
	var positions = engine.trap_movement_start(state, start)
	for move in moves:
		move[0].merge(move[1], true)
	engine.advance_traps(state, start, positions)

func trap_arming_radius_and_expiry() -> bool:
	for kind in ["spike-pit", "bear-trap"]:
		for offset in [0.0, 0.00001]:
			var state = _trap(kind)
			var fighter: Dictionary = state.fighters[0]
			fighter.x = engine.spike_pit_radius + offset
			var trap: Dictionary = state.traps[0]
			_resolve_trap(state, trap.armedAt - 0.000001)
			test.equal(fighter.hp, fighter.maxHp, kind + " unarmed")
			_resolve_trap(state, trap.armedAt)
			var damage: float = engine.balance.bearTrapDamage if kind == "bear-trap" else engine.balance.spikeDamage
			test.equal(fighter.hp, fighter.maxHp - (damage if offset == 0.0 else 0.0), kind + " center boundary")
		var state = _trap(kind)
		var fighter: Dictionary = state.fighters[0]
		var expiry: float = state.traps[0].expiresAt
		state.time = expiry - DT
		_resolve_trap(state, expiry, [[fighter, {"x": engine.spike_pit_radius}]])
		test.equal(fighter.hp, fighter.maxHp, kind + " arrival exactly at expiry")
		test.equal(state.traps, [], kind + " expires")
		state = _trap(kind)
		fighter = state.fighters[0]
		expiry = state.traps[0].expiresAt
		state.time = expiry - DT
		fighter.x = 0.0
		_resolve_trap(state, expiry - 0.000001)
		test.check(fighter.hp < fighter.maxHp, kind + " still triggers immediately before expiry")
	return true

func trap_swept_order_and_root_refresh() -> bool:
	var state = _trap()
	var later: Dictionary = state.fighters[0]
	var earlier: Dictionary = state.fighters[1]
	state.time = state.traps[0].armedAt
	later.merge({"x": -3.0, "y": 0.0}, true)
	earlier.merge({"x": 1.5, "y": 0.0}, true)
	_resolve_trap(state, state.time + 0.1, [[later, {"x": 3.0}], [earlier, {"x": -2.0}]])
	test.equal(later.hp, later.maxHp, "later crossing unaffected")
	test.equal(earlier.hp, earlier.maxHp - engine.balance.bearTrapDamage, "earlier crossing wins with outside endpoints")
	test.near(earlier.rootedUntil, state.time + engine.balance.trapRoot, "root uses processing time")
	engine.place_trap(state, earlier, "bear-trap")
	_resolve_trap(state, state.traps[0].armedAt)
	test.near(earlier.rootedUntil, state.time + engine.balance.trapRoot, "root refresh does not stack")
	test.equal(earlier.hp, earlier.maxHp - 2 * engine.balance.bearTrapDamage, "both hits deal damage")

	state = _trap("spike-pit")
	var first: Dictionary = state.fighters[0]
	var second: Dictionary = state.fighters[1]
	first.merge({"x": 0.0, "y": 0.0, "hp": engine.balance.spikeDamage}, true)
	second.merge({"x": 0.0, "y": 0.0}, true)
	state.fighters.reverse()
	engine.place_trap(state, first, "bear-trap")
	_resolve_trap(state, state.traps[0].armedAt)
	test.equal(first.hp, 0.0, "tie breaks by ID; first trap kills")
	test.equal(first.get("rootedUntil"), null, "dead fighters cannot be rooted")
	test.equal(second.hp, second.maxHp - engine.balance.bearTrapDamage, "second trap skips corpse")
	test.equal(state.supportKillRewardStones, 0, "trap kill is unattributed")
	return true

func trap_eligible_fighters() -> bool:
	for index in range(7):
		var state = _trap()
		var fighter: Dictionary = state.fighters[index]
		fighter.merge({"x": 0.0, "y": 0.0, "shield": true, "parryUntil": 5.0}, true)
		_resolve_trap(state, state.traps[0].armedAt)
		test.equal(fighter.hp, fighter.maxHp - engine.balance.bearTrapDamage, "every species triggers through defense")
	for pose in ["airborne", "fallen", "rising"]:
		var state = _trap()
		var fighter: Dictionary = state.fighters[0]
		fighter.merge({"x": 0.0, "y": 0.0, "pose": pose}, true)
		_resolve_trap(state, state.traps[0].armedAt)
		if pose == "airborne":
			test.equal(fighter.hp, fighter.maxHp, "airborne cannot trigger")
			_resolve_trap(state, state.time + 0.1, [[fighter, {"pose": "fallen"}]])
		test.equal(fighter.hp, fighter.maxHp - engine.balance.bearTrapDamage, "grounded " + pose)
	return true

func root_allows_turning_combat_and_separation() -> bool:
	var state = _pair()
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	a.rootedUntil = 3.0
	a.stamina = 2.0
	b.x = -4.0
	state.time = a.rootedUntil - 0.001
	engine.act(state, a, 0.1)
	test.equal(a.x, 0.0, "root prevents chase")
	test.check(a.facing != 0.0 and a.stamina > 2.0, "can turn and regenerate")
	state.time = a.rootedUntil
	engine.act(state, a, 0.1)
	test.check(a.x < 0, "can move at exact expiry")
	for weapon in ["fists", "bow"]:
		state = _pair()
		a = state.fighters[0]
		b = state.fighters[1]
		a.rootedUntil = 3.0
		engine.equip(a, weapon)
		b.x = 4.0 if weapon == "bow" else 1.0
		engine.act(state, a, DT)
		test.equal(a.pose, "attack", "rooted windup " + weapon)
		state.time = a.poseUntil
		engine.act(state, a, DT)
		test.check((state.arrows.size() == 1 if weapon == "bow" else b.hp < b.maxHp), "rooted attack " + weapon)
		test.equal(a.x, 0.0, "attack does not remove root")
	a.x = engine.arena_radius + 0.5
	b.x = a.x
	engine.separate_fighters(state)
	test.check(a.x < engine.arena_radius, "separation and boundary correction still work")
	engine.apply_health_damage(state, a, a.hp)
	test.equal(a.get("rootedUntil"), null, "death clears root")
	state.time = 4.0
	engine.advance_control(state, a)
	test.equal(a.pose, "dead", "expiry cannot revive")
	return true

func damage_rewards() -> bool:
	for supported in [false, true]:
		var state: Dictionary = engine.create_arena(42)
		var wolf: Dictionary = state.fighters[0]
		state.supportedId = wolf.id if supported else state.fighters[6].id
		for index in [1, 2]:
			var victim: Dictionary = state.fighters[index]
			state.time = float(index)
			engine.apply_health_damage(state, victim, victim.hp, wolf.id)
			test.equal(wolf.buffs.size(), 1, "living wolf kill refreshes fury")
			test.near(wolf.buffs[0].until, state.time + engine.balance.furyDuration, "fury deadline refreshed")
		var rewards: int = state.supportKillRewardStones
		test.check(rewards > 0 if supported else rewards == 0, "only supported kills yield stones")
		state.time = wolf.buffs[0].until + DT
		engine.sync_stamina(wolf, state.time)
		test.equal(wolf.buffs, [], "fury expires")
		var deer: Dictionary = state.fighters[6]
		test.check(state.fighters.slice(0, 6).all(func(fighter): return deer.speed > fighter.speed), "deer fastest")
	return true

func trap_pause_and_settlement() -> bool:
	var state = _trap()
	state.status = "running"
	var a: Dictionary = state.fighters[0]
	a.x = 0.0
	engine.toggle_arena(state)
	var before: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 30.0)
	test.equal(state, before, "pause freezes trap arming and lifetime")
	engine.toggle_arena(state)
	engine.advance_arena(state, engine.balance.trapArm + DT)
	test.check(a.has("rootedUntil"), "trap arms on resumed game time")
	engine.toggle_arena(state)
	before = state.duplicate(true)
	engine.advance_arena(state, 30.0)
	test.equal(state, before, "pause freezes root")
	var restarted: Dictionary = engine.create_arena(state.seed)
	test.equal(restarted.traps, [], "retry clears traps")
	test.equal(restarted.fighters[0].get("rootedUntil"), null, "retry clears root")
	state = _trap()
	state.status = "running"
	for fighter in state.fighters.slice(1):
		fighter.hp = 0
	engine.advance_arena(state, DT)
	test.equal(state.status, "finished", "untriggered trap cannot delay end")
	test.equal(state.traps, [], "finished battle clears traps")
	return true
