extends RefCounted

const DT: float = 1.0 / 30.0
var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [bear_trap_command_lifecycle, spike_pit_sweeps_during_advance, spike_pit_arming_and_expiry, lethal_trap_clears_root]

func _scene(kind: String) -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	state.fighters = state.fighters.slice(0, 2)
	state.fighters[0].merge({"x": 0.0, "y": 0.0, "speed": 0.0, "nextAttack": INF}, true)
	state.fighters[1].merge({"x": 5.0, "y": 0.0, "speed": 0.0, "nextAttack": INF}, true)
	_deal(state, kind)
	return state

func _deal(state: Dictionary, kind: String) -> void:
	state.hand = [{"id": state.nextId, "cardId": kind}]
	state.nextId += 1
	state.stones = [{"id": state.nextId, "color": "red"}, {"id": state.nextId + 1, "color": "green"}]
	state.nextId += 2

func _play(state: Dictionary) -> bool:
	var payment: Array = state.stones.map(func(stone): return stone.id)
	return engine.play_card(state, state.hand[0].id, {"x": 0.0, "y": 0.0}, payment)

func bear_trap_command_lifecycle() -> bool:
	var state = _scene("bear-trap")
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	engine.toggle_arena(state)
	var prior_delivery = {"itemId": -1, "handCardId": -2, "itemKind": "sword", "launchedAt": 0.0}
	state.latestThrow = prior_delivery.duplicate(true)
	test.check(_play(state), "paused placement")
	test.equal(state.latestThrow, prior_delivery, "placement preserves delivery feedback")
	test.equal(state.items, [], "does not create a flying item")
	var frozen: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 30.0)
	test.equal(state, frozen, "paused placement does not arm")
	engine.toggle_arena(state)
	engine.advance_arena(state, engine.balance.trapArm)
	test.equal(a.hp, a.maxHp - engine.balance.bearTrapDamage, "arms at configured deadline")
	test.near(a.get("rootedUntil", -1.0), state.time + engine.balance.trapRoot, "root deadline")
	for seed in [state.seed, state.seed + 1]:
		var fresh: Dictionary = engine.create_arena(seed)
		test.equal(fresh.traps, [], "fresh arena clears traps")
		test.check(fresh.fighters.all(func(fighter): return fighter.get("rootedUntil") == null), "fresh arena clears every root")
	b.hp = 0.0
	state.arrows = [{"id": state.nextId, "ownerId": b.id, "x": -6.0, "y": -5.0, "vx": 0.0, "vy": 0.0,
		"damage": 1.0, "expiresAt": state.time + 0.4}]
	state.nextId += 1
	_deal(state, "bear-trap")
	var before: Dictionary = state.duplicate(true)
	test.check(not _play(state), "new trap rejected while final arrow drains")
	test.equal(state, before, "terminal rejection preserves RNG and cards")
	engine.advance_arena(state, 0.5)
	test.equal(state.get("winnerId"), a.id, "victory after final arrow")
	test.check(state.time < a.rootedUntil, "survivor root does not delay result")

	var first = _scene("bear-trap")
	var second = _scene("bear-trap")
	var fast = _scene("bear-trap")
	for sample in [first, second, fast]:
		test.check(_play(sample), "seeded command")
	engine.advance_arena(first, 1.0)
	engine.advance_arena(second, 1.0)
	fast.speed = 2.0
	engine.advance_arena(fast, 0.5)
	fast.speed = 1.0
	test.equal(first, second, "same seed and trap command replay")
	test.equal(first, fast, "trap equivalent at double speed")
	return true

func spike_pit_sweeps_during_advance() -> bool:
	var state = _scene("spike-pit")
	var runner: Dictionary = state.fighters[0]
	var other: Dictionary = state.fighters[1]
	runner.x = -2.0
	other.x = 6.0
	test.check(_play(state), "place spike pit")
	engine.advance_arena(state, engine.balance.trapArm + 3.0 * DT)
	test.equal(state.traps.size(), 1, "armed pit waiting")
	var competing: Dictionary = state.duplicate(true)
	runner.speed = 120.0
	engine.advance_arena(state, DT)
	test.check(runner.x > engine.spike_pit_radius, "both sampled positions outside")
	test.equal(runner.hp, runner.maxHp - engine.balance.spikeDamage, "swept crossing registers")
	test.equal(other.hp, other.maxHp, "only crossing fighter affected")
	test.equal(state.traps, [], "pit consumed")
	var later: Dictionary = competing.fighters[0]
	var earlier: Dictionary = competing.fighters[1]
	later.merge({"speed": 120.0, "radius": 0.05}, true)
	earlier.merge({"x": 1.5, "speed": 60.0, "radius": 0.05}, true)
	competing.fighters = [earlier, later]
	engine.advance_arena(competing, DT)
	test.equal(earlier.hp, earlier.maxHp - engine.balance.spikeDamage, "earliest crossing wins")
	test.equal(later.hp, later.maxHp, "later crossing loses")
	return true

func spike_pit_arming_and_expiry() -> bool:
	var state = _scene("spike-pit")
	var first: Dictionary = state.fighters[0]
	var second: Dictionary = state.fighters[1]
	var third: Dictionary = engine.create_arena(42).fighters[2]
	var fourth: Dictionary = engine.create_arena(42).fighters[3]
	first.merge({"x": -engine.spike_pit_radius * 0.6, "radius": 0.2, "hp": engine.balance.spikeDamage,
		"shield": true, "parryUntil": 3.0}, true)
	second.merge({"x": engine.spike_pit_radius * 0.6, "radius": 0.2}, true)
	third.merge({"x": 0.0, "y": 0.0, "pose": "airborne", "poseUntil": 3.0, "speed": 0.0}, true)
	fourth.merge({"x": 0.0, "y": 0.0, "hp": 0.0}, true)
	state.fighters = [fourth, third, second, first]
	state.supportedId = second.id
	engine.toggle_arena(state)
	test.check(_play(state), "place paid spike pit while paused")
	test.equal(state.stones.size(), engine.balance.playStones, "exact trap payment replenishes")
	var frozen: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 2.0)
	test.equal(state, frozen, "unarmed pit frozen while paused")
	engine.toggle_arena(state)
	engine.advance_arena(state, engine.balance.trapArm - 3.0 * DT)
	test.equal(first.hp, engine.balance.spikeDamage, "does not hit before arming")
	engine.advance_arena(state, 6.0 * DT)
	test.equal(first.hp, 0.0, "only eligible lowest-ID fighter dies, bypassing shield")
	test.equal(second.hp, second.maxHp, "second eligible fighter unharmed")
	test.equal(third.hp, third.maxHp, "airborne fighter unharmed")
	test.equal(state.supportKillRewardStones, 0, "spike has no fighter attribution")
	test.equal(state.traps, [], "spike consumed once")

	state = _scene("spike-pit")
	first = state.fighters[0]
	first.x = -4.0
	test.check(_play(state), "place spike pit away from bodies")
	var expires: float = state.traps[0].expiresAt
	state.speed = 2.0
	engine.advance_arena(state, (expires - DT) / state.speed)
	test.equal(state.traps.size(), 1, "alive a tick before expiry at double speed")
	engine.advance_arena(state, DT)
	test.equal(state.traps, [], "expires at double speed")
	first.x = 0.0
	engine.advance_arena(state, DT)
	test.equal(first.hp, first.maxHp, "expired pit cannot harm fighter")
	return true

func lethal_trap_clears_root() -> bool:
	var state = _scene("bear-trap")
	var wolf: Dictionary = state.fighters[0]
	var victim: Dictionary = state.fighters[1]
	wolf.x = 4.0
	victim.x = 0.0
	victim.hp = engine.balance.bearTrapDamage
	victim.shield = true
	victim.parryUntil = 5.0
	victim.rootedUntil = 2.0
	var stamina: float = victim.stamina
	test.check(_play(state), "place lethal bear trap")
	var stones: Array = state.stones.duplicate(true)
	engine.advance_arena(state, engine.balance.trapArm)
	test.equal(victim.hp, 0.0, "trap kills through shield and parry")
	test.equal(victim.pose, "dead", "dead pose")
	test.equal(victim.get("rootedUntil"), null, "lethal trap clears earlier root")
	test.equal(victim.stamina, stamina, "no defense stamina spent")
	test.equal(wolf.buffs, [], "no wolf fury")
	test.equal(state.stones, stones, "no extra reward stones")
	test.equal(state.supportKillRewardStones, 0, "no support reward")
	return true
