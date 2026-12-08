extends RefCounted

var engine
var check: Callable

func _init(core, report: Callable) -> void:
	engine = core
	check = report

func tests() -> Array[Callable]:
	return [lethal_over_overheal, area_midpoint_double_kill, payment_preserves_required_color]

func scenario(seed: int) -> Dictionary:
	var state: Dictionary = engine.create_arena(seed)
	if not engine.configure_match(state, {
		"supportedId": state.fighters[0].id, "opponentCount": 1, "difficulty": "normal",
	}):
		check.call(false,"one opponent fixture configures")
		return {}
	engine.toggle_arena(state)
	var actor: Dictionary = state.opponents[0]
	var ally: Dictionary = {}
	var enemies: Array[Dictionary] = []
	for fighter: Dictionary in state.fighters:
		fighter.nextAttack = 999.0
		fighter.x = 0.0
		fighter.y = 5.0
		if fighter.id == actor.supportedId:
			ally = fighter
		else:
			enemies.append(fighter)
	actor.nextActionAt = state.time
	return {"state":state,"actor":actor,"ally":ally,"enemies":enemies}

func give_inventory(fixture: Dictionary, cards: Array, colors: Array) -> void:
	var state: Dictionary = fixture.state
	var actor: Dictionary = fixture.actor
	actor.hand = []
	actor.stones = []
	for card_id in cards:
		actor.hand.append({"id":state.nextId,"cardId":card_id})
		state.nextId += 1
	for color in colors:
		actor.stones.append({"id":state.nextId,"color":color})
		state.nextId += 1

func lethal_over_overheal() -> bool:
	var fixture := scenario(4101)
	if fixture.is_empty():
		return false
	var ally: Dictionary = fixture.ally
	var enemy: Dictionary = fixture.enemies[0]
	ally.y = 0.0
	ally.hp = ally.maxHp - 1.0
	enemy.x = -0.9
	enemy.y = 0.0
	enemy.facing = 0.0
	enemy.nextAttack = fixture.state.time
	enemy.hp = 1.0
	var ally_hp: float = ally.hp
	give_inventory(fixture,["growth","lightning"],["green","yellow","black","red"])

	engine.advance_opponents(fixture.state)

	var action: Dictionary = fixture.actor.lastAction
	check.call(action.get("cardId") == "lightning" and action.get("target",{}).get("fighterId") == enemy.id
		and enemy.hp <= 0.0 and ally.hp == ally_hp,
		"remove the adjacent lethal target instead of healing one missing HP (action=%s)" % action)
	return true

func area_midpoint_double_kill() -> bool:
	var fixture := scenario(4102)
	if fixture.is_empty():
		return false
	var ally: Dictionary = fixture.ally
	var left: Dictionary = fixture.enemies[0]
	var right: Dictionary = fixture.enemies[1]
	var radius: float = engine.cards["divine-wrath"].areaRadius
	left.x = -radius * 0.75
	right.x = radius * 0.75
	left.y = 0.0
	right.y = 0.0
	left.hp = 1.0
	right.hp = 1.0
	for enemy: Dictionary in fixture.enemies.slice(2):
		enemy.hp = 0.0
	ally.y = -4.0
	var ally_hp: float = ally.hp
	give_inventory(fixture,["divine-wrath"],["red","red","red","red"])

	engine.advance_opponents(fixture.state)

	var action: Dictionary = fixture.actor.lastAction
	check.call(action.get("cardId") == "divine-wrath" and left.hp <= 0.0
		and right.hp <= 0.0 and ally.hp == ally_hp,
		"one legal area cast between separate enemies kills both without friendly fire (action=%s)" % action)
	return true

func payment_preserves_required_color() -> bool:
	for reverse_order: bool in [false,true]:
		var fixture := scenario(4103)
		if fixture.is_empty():
			return false
		var ally: Dictionary = fixture.ally
		var enemy: Dictionary = fixture.enemies[0]
		ally.y = 0.0
		ally.hp = 1.0
		enemy.x = -0.9
		enemy.y = 0.0
		enemy.facing = 0.0
		enemy.nextAttack = fixture.state.time
		give_inventory(fixture,["growth","lightning"],["red","green","yellow","black"])
		var actor: Dictionary = fixture.actor
		var red_id: int = actor.stones[0].id
		var green_id: int = actor.stones[1].id
		var yellow_id: int = actor.stones[2].id
		var black_id: int = actor.stones[3].id
		if reverse_order:
			actor.stones.reverse()
			actor.hand.reverse()

		engine.advance_opponents(fixture.state)

		var action: Dictionary = actor.lastAction
		var remaining: Array = actor.stones.map(func(stone: Dictionary): return stone.id)
		check.call(action.get("cardId") == "growth" and ally.hp > 1.0 and red_id in remaining
			and green_id not in remaining and yellow_id not in remaining and black_id not in remaining,
			"emergency heal preserves the existing red stone for lightning (reverse=%s, action=%s, stones=%s)"
			% [reverse_order,action,remaining])
	return true
