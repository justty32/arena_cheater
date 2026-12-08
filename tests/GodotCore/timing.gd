extends RefCounted

var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [paused_casts_and_deliveries, standing_stamina_recovery]

func _play(state: Dictionary, kind: String, target: Dictionary) -> bool:
	var cost: Dictionary = engine.cards[kind].cost
	var card_id: int = state.nextId
	state.nextId += 1
	state.hand.append({"id": card_id, "cardId": kind})
	var colors: Array = []
	for color in cost.colored:
		for i in range(int(cost.colored[color])):
			colors.append(color)
	for i in range(int(cost.generic)):
		colors.append("blue")
	var payment: Array = []
	for color in colors:
		payment.append(state.nextId)
		state.stones.append({"id": state.nextId, "color": color})
		state.nextId += 1
	return engine.play_card(state, card_id, target, payment)

func paused_casts_and_deliveries() -> bool:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	engine.toggle_arena(state)
	var target: Dictionary = state.fighters[0]
	test.equal(state.status, "paused", "pause before issuing commands")
	test.check(_play(state, "bloodlust", {"fighterId": target.id}), "cast bloodlust during pause")
	test.check(_play(state, "sword", {"x": 0, "y": 0}), "launch sword during pause")
	for fighter in state.fighters:
		fighter.merge({"x": 6.0, "y": 0.0, "speed": 0.0, "nextAttack": INF}, true)
	var paused = state.duplicate(true)
	engine.advance_arena(state, 10)
	test.deep_equal(state, paused, "ten paused seconds preserve entire post-cast state")
	engine.toggle_arena(state)
	for tick in range(15):
		engine.advance_arena(state, 1.0 / 30.0)
	test.near(state.time, 0.5, "fifteen resumed ticks advance half a second")
	test.equal(target.buffs[0].kind, "bloodlust", "cast stays on original fighter")
	test.near(target.buffs[0].until - state.time, 4.5, "bloodlust spends only resumed game time")
	test.check(state.items[0].y < paused.items[0].y, "new sword advances toward aim after resume")
	return true

func standing_stamina_recovery() -> bool:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	var fighter: Dictionary = state.fighters[0]
	state.fighters = [fighter]
	fighter.merge({"stamina": 0.0, "lastAttack": 0.0, "lastMoved": 0.0}, true)
	for checkpoint in [[1.99, 0.0], [2.0, 0.1], [3.0, 0.3]]:
		state.time = checkpoint[0]
		engine.act(state, fighter, 0.1)
		test.near(fighter.stamina, checkpoint[1], "standing fighter stamina at %s seconds" % state.time)
		test.equal(fighter.pose, "idle", "no opponent to pursue or attack")
	return true
