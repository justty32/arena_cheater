extends "res://tests/GodotCore/opponent_strategy_scenarios.gd"

func _init(core, report: Callable) -> void:
	super(core,report)

func tests() -> Array[Callable]:
	return [urgent_heal_over_distant_kill, airborne_arrow_outlives_its_shooter, same_step_arrows_use_one_parry,
		control_skips_redundant_trap, moving_target_triggers_armed_trap,
		moving_target_hit_by_throw, safe_equipment_reaches_supporter]

func airborne_arrow_outlives_its_shooter() -> bool:
	for incoming: bool in [true,false]:
		var fixture := scenario(4305)
		if fixture.is_empty():
			return false
		var state: Dictionary = fixture.state
		var ally: Dictionary = fixture.ally
		var shooter: Dictionary = fixture.enemies[0]
		var actor: Dictionary = fixture.actor
		for fighter: Dictionary in state.fighters:
			fighter.speed = 0.0
		ally.y = 0.0
		ally.hp = 8.0
		ally.maxHp = 12.0
		ally.facing = PI
		ally.shield = false
		shooter.x = -4.0
		shooter.y = 0.0
		shooter.hp = 1.0
		shooter.weapon = "bow"
		shooter.attack = 5.0
		shooter.pose = "idle"
		state.arrows.append({"id":state.nextId,"ownerId":shooter.id,"x":-2.0,"y":0.0,
			"vx":engine.balance.arrowSpeed * (1.0 if incoming else -1.0),"vy":0.0,
			"damage":9.0,"expiresAt":state.time + 0.5})
		state.nextId += 1
		give_inventory(fixture,["lightning","growth"],["red","yellow","black","green"])
		if incoming:
			var killed_first: Dictionary = state.duplicate(true)
			killed_first.fighters[state.fighters.find(shooter)].hp = 0.0
			killed_first.opponents[0].nextActionAt = INF
			engine.advance_arena(killed_first,0.55)
			check.call(killed_first.fighters[state.fighters.find(ally)].hp == 0.0,
				"the same arrow kills an unhealed supporter even after its shooter dies")
		engine.advance_opponents(state)
		var action: Dictionary = actor.lastAction
		if incoming:
			var healed_hp: float = ally.hp
			check.call(action.get("cardId") == "growth" and healed_hp > 8.0 and shooter.hp == 1.0,
				"the already flying lethal arrow makes immediate healing the useful action (actual=%s)" % action)
			engine.advance_arena(state,0.55)
			check.call(state.arrows.is_empty() and ally.hp > 0.0 and ally.hp < healed_hp,
				"the arrow actually hits and the healed supporter survives")
		else:
			check.call(action.get("cardId") == "lightning" and shooter.hp <= 0.0 and ally.hp == 8.0,
				"reversing the arrow permits the kill instead of healing (actual=%s)" % action)
			engine.advance_arena(state,0.55)
			check.call(ally.hp == 8.0,"the outgoing arrow never harms the supporter")
	return true

func same_step_arrows_use_one_parry() -> bool:
	var fixture := scenario(4306)
	if fixture.is_empty():
		return false
	var state: Dictionary = fixture.state
	var ally: Dictionary = fixture.ally
	var shooter: Dictionary = fixture.enemies[0]
	for fighter: Dictionary in state.fighters:
		fighter.speed = 0.0
	ally.y = 0.0
	ally.hp = 8.0
	ally.maxHp = 12.0
	ally.facing = PI
	ally.shield = true
	ally.stamina = engine.balance.parryStamina
	ally.parryUntil = state.time + 0.25
	shooter.x = -4.0
	shooter.y = 0.0
	shooter.hp = 1.0
	shooter.weapon = "bow"
	shooter.attack = 5.0
	var contact_radius: float = ally.radius + engine.balance.arrowPadding
	for damage: float in [12.0,9.0]:
		state.arrows.append({"id":state.nextId,"ownerId":shooter.id,
			"x":-contact_radius - 0.1,"y":0.0,"vx":engine.balance.arrowSpeed,"vy":0.0,
			"damage":damage,"expiresAt":state.time + 0.5})
		state.nextId += 1
	give_inventory(fixture,["lightning","growth"],["red","yellow","black","green"])
	var without_heal: Dictionary = state.duplicate(true)
	var control_ally: Dictionary = without_heal.fighters[state.fighters.find(ally)]
	without_heal.opponents[0].nextActionAt = INF
	engine.advance_arena(without_heal,engine.STEP)
	check.call(without_heal.arrows.is_empty() and control_ally.parryUntil == 0.0 and control_ally.hp == 0.0,
		"one parry cannot stop two arrows in a single fixed step")
	engine.advance_opponents(state)
	var action: Dictionary = fixture.actor.lastAction
	check.call(action.get("cardId") == "growth" and ally.hp == 12.0 and shooter.hp == 1.0,
		"the second arrow makes healing urgent despite an active parry (actual=%s)" % action)
	engine.advance_arena(state,engine.STEP)
	check.call(state.arrows.is_empty() and ally.parryUntil == 0.0 and is_equal_approx(ally.hp,3.0),
		"healed supporter parries the first arrow in array order and survives the second")
	return true

func urgent_heal_over_distant_kill() -> bool:
	var fixture := scenario(4300)
	if fixture.is_empty():
		return false
	var state: Dictionary = fixture.state
	var ally: Dictionary = fixture.ally
	var attacker: Dictionary = fixture.enemies[0]
	var distant: Dictionary = fixture.enemies[1]
	ally.y = 0.0
	ally.hp = 1.0
	attacker.x = -0.9
	attacker.y = 0.0
	attacker.facing = 0.0
	attacker.pose = "attack"
	attacker.targetId = ally.id
	attacker.poseUntil = state.time + 0.1
	distant.x = 3.0
	distant.y = 3.0
	distant.hp = 1.0
	give_inventory(fixture,["lightning","growth"],["red","yellow","black","green"])
	engine.advance_opponents(state)
	var action: Dictionary = fixture.actor.lastAction
	check.call(action.get("cardId") == "growth" and ally.hp > 1.0 and distant.hp == 1.0,
		"healing the endangered supporter takes priority over killing an uninvolved rival (actual=%s)" % action)
	return true

func control_skips_redundant_trap() -> bool:
	for already_covered: bool in [false,true]:
		var fixture := scenario(4301)
		if fixture.is_empty():
			return false
		var state: Dictionary = fixture.state
		var actor: Dictionary = fixture.actor
		var enemy: Dictionary = setup_chase(fixture,-2.0,0.0,2.0,0.0)
		give_inventory(fixture,["bear-trap"],["yellow","black"])
		actor.redrawAvailableAt = state.time + 5.0
		if already_covered:
			enemy.rootedUntil = state.time + 5.0
			engine.place_trap(state,{"x":enemy.x,"y":enemy.y},"bear-trap")
			state.traps[0].armedAt = state.time
		var snapshot: Dictionary = state.duplicate(true)
		engine.advance_opponents(state)
		if already_covered:
			snapshot.opponents[0].nextActionAt = actor.nextActionAt
			check.call(state == snapshot,"existing control and trap coverage prevent redundant spending")
		else:
			check.call(actor.lastAction.get("cardId") == "bear-trap" and state.traps.size() == 1,
				"the same uncovered pursuit permits a useful trap")
	return true

func moving_target_triggers_armed_trap() -> bool:
	var fixture := scenario(4302)
	if fixture.is_empty():
		return false
	var state: Dictionary = fixture.state
	var actor: Dictionary = fixture.actor
	var enemy: Dictionary = setup_chase(fixture,-2.0,0.0,2.0,0.0)
	var initial := {"x":enemy.x,"y":enemy.y}
	var original_hp: float = enemy.hp
	var ally_hp: float = fixture.ally.hp
	give_inventory(fixture,["bear-trap"],["yellow","black"])
	engine.advance_opponents(state)
	var action: Dictionary = actor.lastAction
	if not check_kind(action,"bear-trap","a marching enemy merits an intercept trap"):
		return true
	if state.traps.size() != 1:
		check.call(false,"the accepted trap creates one trap")
		return true
	var trap: Dictionary = state.traps[0]
	check.call(engine.distance(initial,trap) > engine.spike_pit_radius,
		"armed trap intercept lies beyond the moving target's initial footprint")
	var before_arm: float = engine.balance.trapArm - engine.STEP
	engine.advance_arena(state,before_arm)
	check.call(state.time < trap.armedAt and enemy.hp == original_hp and state.traps.size() == 1
		and engine.distance(initial,enemy) > 0.0,
		"the moving enemy advances while the unarmed trap deals no damage")
	engine.advance_arena(state,engine.STEP + 0.25)
	check.call(enemy.hp < original_hp and fixture.ally.hp == ally_hp and state.traps.is_empty(),
		"the moving enemy trips the armed trap while the supporter remains safe")
	return true

func moving_target_hit_by_throw() -> bool:
	var fixture := scenario(4303)
	if fixture.is_empty():
		return false
	var state: Dictionary = fixture.state
	var actor: Dictionary = fixture.actor
	var enemy: Dictionary = setup_chase(fixture,-2.0,3.0,4.0,3.0)
	var initial := {"x":enemy.x,"y":enemy.y}
	var original_hp: float = enemy.hp
	var ally_hp: float = fixture.ally.hp
	give_inventory(fixture,["stone"],["yellow"])
	var original_aim_state: Dictionary = state.duplicate(true)
	check_original_throw_misses(original_aim_state,initial,enemy.id)
	engine.advance_opponents(state)
	if not check_kind(actor.lastAction,"stone","the moving enemy merits a direct throw"):
		return true
	if state.items.is_empty():
		check.call(false,"the accepted throw creates an in-flight item")
		return true
	var flight: float = state.items[0].landsAt - state.time
	engine.advance_arena(state,flight + engine.STEP)
	var impact: Dictionary = actor.get("latestThrow",{}).get("impact",{})
	check.call(impact.get("fighterId") == enemy.id and enemy.hp < original_hp and fixture.ally.hp == ally_hp,
		"the simulated flight contacts the intended moving enemy without damaging the supporter")
	return true

func check_original_throw_misses(state: Dictionary, initial: Dictionary, enemy_id: String) -> void:
	# Both branches use the same physical throw and chase. The control launch uses
	# the normal player card transaction to force exactly the enemy's old location.
	state.opponents[0].nextActionAt = INF
	var enemy: Dictionary = {}
	for fighter: Dictionary in state.fighters:
		if fighter.id == enemy_id:
			enemy = fighter
			break
	var original_hp: float = enemy.hp
	var hand_id: int = state.hand[0].id
	var stone_id: int = state.stones[0].id
	state.hand = [{"id":hand_id,"cardId":"stone"}]
	if not engine.play_card(state,hand_id,initial,[stone_id]):
		check.call(false,"control throw aimed at the initial location is legal")
		return
	var flight: float = state.items[0].landsAt - state.time
	engine.advance_arena(state,flight + engine.STEP)
	var impact: Dictionary = state.get("latestThrow",{}).get("impact",{})
	check.call(not impact.is_empty() and impact.get("fighterId") != enemy_id and enemy.hp == original_hp,
		"aiming at the enemy's original location misses in the same moving scenario")

func safe_equipment_reaches_supporter() -> bool:
	var fixture := scenario(4304)
	if fixture.is_empty():
		return false
	var state: Dictionary = fixture.state
	var actor: Dictionary = fixture.actor
	var ally: Dictionary = fixture.ally
	var enemy: Dictionary = setup_chase(fixture,4.5,2.0,-1.0,2.0)
	enemy.speed = 0.0
	enemy.pose = "idle"
	give_inventory(fixture,["shield"],["yellow","black","red"])
	var ally_hp: float = ally.hp
	engine.advance_opponents(state)
	if not check_kind(actor.lastAction,"shield","safe equipment delivery is selected"):
		return true
	if state.items.is_empty():
		check.call(false,"the accepted delivery creates an in-flight item")
		return true
	var flight: float = state.items[0].landsAt - state.time
	engine.advance_arena(state,flight + 0.3)
	var pickup: Dictionary = actor.get("latestThrow",{}).get("pickup",{})
	check.call(ally.shield and not enemy.shield and ally.hp == ally_hp and pickup.get("fighterId") == ally.id,
		"the actual equipment is picked up by the supporter without injury")
	return true

func setup_chase(fixture: Dictionary, enemy_x: float, enemy_y: float, ally_x: float, ally_y: float) -> Dictionary:
	var enemy: Dictionary = fixture.enemies[0]
	var ally: Dictionary = fixture.ally
	for other: Dictionary in fixture.enemies.slice(1):
		other.hp = 0.0
	ally.x = ally_x
	ally.y = ally_y
	ally.speed = 0.0
	enemy.x = enemy_x
	enemy.y = enemy_y
	enemy.speed = 2.8
	enemy.facing = 0.0
	enemy.pose = "walk"
	enemy.lastMoved = fixture.state.time
	enemy.targetId = ally.id
	return enemy

func check_kind(action: Dictionary, card_id: String, label: String) -> bool:
	var matched: bool = action.get("kind") == "cast" and action.get("cardId") == card_id
	check.call(matched,label + " (actual=%s)" % action)
	return matched
