extends RefCounted

const FIXTURE = "res://tests/parity/fixtures.json"
var arena
var classic
var test

func _init(core_engine, classic_engine, harness) -> void:
	arena = core_engine
	classic = classic_engine
	test = harness

func tests() -> Array[Callable]:
	return [legacy_oracle]

func legacy_oracle() -> bool:
	var fixture: Dictionary = test.load_fixture(FIXTURE)
	test.check(not fixture.get("cases", []).is_empty(), "Legacy oracle has cases")
	for scenario in fixture.get("cases", []):
		var initial: Dictionary = scenario.initial
		var is_arena: bool = scenario.kind == "arena"
		var state: Dictionary = _setup(scenario.name, initial, is_arena)
		if not test.deep_equal(state, initial, scenario.name + "/initial"):
			continue
		for index in range(scenario.steps.size()):
			var step: Dictionary = scenario.steps[index]
			var label: String = "%s/step[%d]/%s" % [scenario.name, index, step.command.op]
			var result = _replay(state, is_arena, step.command)
			var result_ok: bool = test.deep_equal(result, step.result, label + "/result")
			var state_ok: bool = test.deep_equal(state, step.expected, label + "/state")
			if not result_ok or not state_ok:
				break
	return true

func _replay(state: Dictionary, is_arena: bool, command: Dictionary) -> Variant:
	match command.op:
		"toggle":
			if is_arena:
				arena.toggle_arena(state)
			else:
				classic.toggle_battle(state)
		"advance":
			if is_arena:
				arena.advance_arena(state, command.seconds)
			else:
				classic.advance_battle(state, command.seconds)
		"play":
			var card: Dictionary = state.hand[0]
			var payment = arena.find_payment(state, arena.cards[card.cardId].cost)
			return arena.play_card(state, card.id, command.target, [] if payment == null else payment)
		"choose":
			return arena.choose_deliberation(state, state.get("pendingDeliberation"), int(command.index))
		"redraw":
			var ids: Array = []
			for stone in state.stones.slice(0, int(command.count)):
				ids.append(stone.id)
			return arena.redraw_stones(state, state.hand[0].id, ids)
		"cheat":
			return classic.use_cheat(state, command.targetId)
		_:
			test.check(false, "Unknown oracle command " + str(command.op))
	return null

# Reconstruct the original generator inputs with native gameplay types.
func _setup(scenario_name: String, initial: Dictionary, is_arena: bool) -> Dictionary:
	var seed: int = int(initial.seed)
	if not is_arena:
		var state: Dictionary = classic.create_battle(initial.mode, seed)
		state.units[0].hp -= 20
		return state

	var state: Dictionary = arena.create_arena(seed)
	if scenario_name.begins_with("arena-seed-"):
		return state
	state.status = "paused"
	if scenario_name == "redraw-cooldown":
		return state
	if not scenario_name.begins_with("card-"):
		test.check(false, "Unknown setup for " + scenario_name)
		return state

	state.hand = [{"id": state.nextId, "cardId": scenario_name.trim_prefix("card-")}]
	state.nextId += 1
	state.stones.clear()
	for color in ["yellow", "blue", "green", "black", "red"]:
		for index in range(5):
			state.stones.append({"id": state.nextId, "color": color})
			state.nextId += 1
	for index in range(state.fighters.size()):
		var fighter: Dictionary = state.fighters[index]
		fighter.x = 0.0 if index == 0 else 5.0
		fighter.y = 0.0 if index == 0 else index * 0.15
		fighter.nextAttack = 9999.0
		fighter.speed = 0.0
	state.fighters[0].hp -= 5
	return state
