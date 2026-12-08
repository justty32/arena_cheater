extends RefCounted

const FIXTURES = "res://tests/GodotCore/Fixtures/"
var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [entry_rng, resource_checkpoints]

func entry_rng() -> bool:
	var fixture: Dictionary = test.load_fixture(FIXTURES + "entry.json")
	for seed in [42, 2026]:
		var actual: Array = []
		for fighter in engine.create_arena(seed).fighters:
			actual.append([fighter.x, fighter.y, fighter.facing, fighter.nextAttack])
		test.deep_equal(actual, fixture[str(seed)], "entry/%d" % seed)
	return true

func resource_checkpoints() -> bool:
	var fixture: Dictionary = test.load_fixture(FIXTURES + "resource.json")
	for seed in [42, 2026]:
		var state: Dictionary = engine.create_arena(seed)
		engine.toggle_arena(state)
		var expected: Array = fixture[str(seed)]
		_compare(state, expected, seed, 0)
		state.discard.append_array(state.deck)
		state.deck.clear()
		engine.draw_card(state)
		engine.draw_stones(state, 3)
		_compare(state, expected, seed, 1)
		test.check(engine.redraw_stones(state, state.hand[0].id, [state.stones[0].id, state.stones[1].id]), "fixture redraw")
		_compare(state, expected, seed, 2)

		var supported: Dictionary = state.fighters[0]
		var victim: Dictionary = state.fighters[1]
		state.supportedId = supported.id
		victim.hp = 1
		engine.apply_health_damage(state, victim, 1, supported.id)
		_compare(state, expected, seed, 3)
		engine.apply_health_damage(state, victim, 1, supported.id)
		_compare(state, expected, seed, 4)

		state.hand.append({"id": state.nextId, "cardId": "lightning"})
		state.nextId += 1
		state.stones.append({"id": state.nextId, "color": "red"})
		state.nextId += 1
		var spell_victim: Dictionary = state.fighters[2]
		spell_victim.hp = 1
		var payment: Array = engine.find_payment(state, engine.cards.lightning.cost)
		test.check(engine.play_card(state, state.hand.back().id, {"fighterId": spell_victim.id}, payment), "fixture spell kill")
		_compare(state, expected, seed, 5)
	return true

func _compare(state: Dictionary, expected: Array, seed: int, index: int) -> void:
	var projection: Dictionary = {}
	for key in ["randomState", "nextId", "deck", "discard", "hand", "stones", "knownUpcomingCount",
			"redrawAvailableAt", "supportKillRewardStones", "supportedId", "effects", "logs"]:
		projection[key] = state.get(key)
	projection.fighters = []
	for fighter in state.fighters:
		projection.fighters.append({"id": fighter.id, "hp": fighter.hp, "pose": fighter.pose, "buffs": fighter.buffs})
	test.deep_equal(projection, expected[index], "resources/%d/%d" % [seed, index])
