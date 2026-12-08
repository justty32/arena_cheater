extends "res://tests/GodotCore/opponent_strategy_scenarios.gd"

func _init(core, report: Callable) -> void:
	super(core,report)

func tests() -> Array[Callable]:
	return [fixed_steps_replay, evaluation_is_read_only]

func fixed_steps_replay() -> bool:
	var left := create_match(4401,3)
	var right := create_match(4401,3)
	if left.is_empty() or right.is_empty():
		return false
	# Two independently constructed matches receive the same elapsed time and pause events.
	for window: float in [0.5,4.0,4.0,4.0]:
		engine.advance_arena(left,window)
		engine.advance_arena(right,window)
		check.call(left == right,"same seed, public events and steps replay the complete state at %.3f" % left.time)
		engine.toggle_arena(left)
		engine.toggle_arena(right)
		engine.advance_arena(left,0.25)
		engine.advance_arena(right,0.25)
		engine.toggle_arena(left)
		engine.toggle_arena(right)
	check.call(left.opponents.any(func(actor: Dictionary): return not actor.lastAction.is_empty()),
		"the replay reaches live opponent decisions")
	return true

func evaluation_is_read_only() -> bool:
	var fixture := scenario(4402)
	if fixture.is_empty():
		return false
	var ally: Dictionary = fixture.ally
	var actor: Dictionary = fixture.actor
	var state: Dictionary = fixture.state
	give_inventory(fixture,["growth","lightning"],["red","green","yellow","black"])
	actor.deck = ["stone","bow","lightning"]
	actor.knownUpcomingCount = 1
	ally.hp = 1.0
	var session: Dictionary = actor.duplicate()
	session.merge({"status":state.status,"time":state.time,"fighters":state.fighters,
		"items":state.items,"traps":state.traps,"effects":state.effects,"logs":state.logs},true)
	var before: Dictionary = session.duplicate(true)
	var world_before: Dictionary = state.duplicate(true)
	var result: Dictionary = engine.Policy.choose(engine.ctx,session,ally)
	check.call(not result.is_empty() and session == before and state == world_before,
		"evaluating useful options leaves the caller's shared world and inventory untouched")
	return true

func benchmark() -> bool:
	const WARMUP = 12
	const SAMPLES = 120
	var template := create_match(4403,6)
	if template.is_empty():
		return false
	for actor: Dictionary in template.opponents:
		give_inventory({"state":template,"actor":actor},
			["growth","lightning","divine-wrath","stone","bear-trap"],["red","red","red","red","green","black","yellow"])
		actor.nextActionAt = template.time
	for fighter: Dictionary in template.fighters:
		fighter.hp = fighter.maxHp - 2.0
	for index in WARMUP:
		var warm: Dictionary = template.duplicate(true)
		engine.advance_opponents(warm)
	var durations: Array[int] = []
	var all_due_evaluated: bool = true
	for index in SAMPLES:
		var state: Dictionary = template.duplicate(true)
		var started := Time.get_ticks_usec()
		engine.advance_opponents(state)
		durations.append(Time.get_ticks_usec() - started)
		all_due_evaluated = all_due_evaluated and state.opponents.all(
			func(actor: Dictionary): return actor.nextActionAt > state.time)
	check.call(all_due_evaluated,"every benchmark sample evaluates all six due seats")
	durations.sort()
	print("Opponent strategy six-seat decision time: samples=%d p95=%dµs p99=%dµs max=%dµs" % [
		durations.size(),percentile(durations,0.95),percentile(durations,0.99),durations.back()])
	return true

func percentile(samples: Array[int], fraction: float) -> int:
	return samples[ceili(samples.size() * fraction) - 1]

func create_match(seed: int, count: int) -> Dictionary:
	var state: Dictionary = engine.create_arena(seed)
	if not engine.configure_match(state, {
		"supportedId":state.fighters[0].id,"opponentCount":count,"difficulty":"normal",
	}):
		check.call(false,"fixture configures %d opponents" % count)
		return {}
	engine.toggle_arena(state)
	return state
