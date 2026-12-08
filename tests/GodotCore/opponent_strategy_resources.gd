extends "res://tests/GodotCore/opponent_strategy_scenarios.gd"

func _init(core, report: Callable) -> void:
	super(core,report)

func tests() -> Array[Callable]:
	return [redraw_preserves_key_inventory, waits_without_benefit, recovery_before_landing_allows_delivery,
		redundant_intuition_draws_known_card,
		hidden_inputs_do_not_choose_payment, revealed_replacement_changes_payment,
		deliberation_uses_only_the_revealed_offer]

func redraw_preserves_key_inventory() -> bool:
	for reversed: bool in [false,true]:
		var fixture := scenario(4201)
		if fixture.is_empty():
			return false
		var actor: Dictionary = fixture.actor
		var ally: Dictionary = fixture.ally
		ally.y = -4.0
		for index in fixture.enemies.size():
			var enemy: Dictionary = fixture.enemies[index]
			enemy.x = -1.8 if index == 0 else 1.8
			enemy.y = 0.0
			enemy.hp = 1.0 if index < 2 else 0.0
		# One red short of a lethal wrath. Growth has no target and cannot be paid.
		give_inventory(fixture,["divine-wrath","growth"],["red","red","red","black"])
		var wrath_id: int = actor.hand[0].id
		var discard_id: int = actor.hand[1].id
		var spare_id: int = actor.stones[3].id
		var red_ids: Array = stone_ids(actor).slice(0,3)
		var original_stones: Array = stone_ids(actor)
		var previous_discard: Array = actor.discard.duplicate()
		actor.deck = ["bow","sword"]
		if reversed:
			actor.hand.reverse()
			actor.stones.reverse()
		var player_before: Array = [fixture.state.hand.duplicate(true),fixture.state.stones.duplicate(true)]
		engine.advance_opponents(fixture.state)
		var retained: Array = stone_ids(actor)
		var hand_ids: Array = actor.hand.map(func(card: Dictionary): return card.id)
		var action: Dictionary = actor.lastAction
		check.call(action.get("kind") == "redraw" and wrath_id in hand_ids and discard_id not in hand_ids
			and spare_id not in retained and red_ids.all(func(id): return id in retained)
			and actor.redrawAvailableAt > fixture.state.time,
			"redraw discards the unusable card and spare stone (reverse=%s, action=%s)" % [reversed,action])
		var drawn: Array = actor.hand.filter(func(card: Dictionary): return card.id != wrath_id)
		var drawn_stones: Array = retained.filter(func(id): return id not in original_stones)
		check.call(drawn.size() == 1 and drawn[0].cardId == "sword" and actor.deck == ["bow"]
			and actor.discard == previous_discard + ["growth"],
			"redraw puts the fixed top card in hand and the discarded card in the discard pile")
		check.call(drawn_stones.size() == 1 + int(engine.balance.redrawBonus)
			and retained.size() == original_stones.size() + int(engine.balance.redrawBonus),
			"redraw replaces the surrendered stone and grants the configured bonus")
		check.call(player_before == [fixture.state.hand,fixture.state.stones],
			"the player's inventory is independent of an opponent redraw")
	return true

func waits_without_benefit() -> bool:
	for variant in 5:
		var cooldown: bool = variant == 4
		var fixture := scenario(4202)
		if fixture.is_empty():
			return false
		var actor: Dictionary = fixture.actor
		var ally: Dictionary = fixture.ally
		var state: Dictionary = fixture.state
		configure_equipment_window(fixture)
		if cooldown:
			give_inventory(fixture,["growth"],["blue"])
			actor.redrawAvailableAt = state.time + 2.0
		else:
			give_inventory(fixture,["shield"],["blue","yellow","black"])
		if variant == 0:
			var flight_time: float = engine.distance(engine.throw_origin,ally) / engine.balance.throwSpeed
			flight_time += engine.balance.throwDelay
			check.call(ally.poseUntil - state.time > flight_time,
				"the supporter's short recovery still outlasts a shield thrown this turn")
		actor.knownUpcomingCount = 1
		actor.deck = ["pot","stone","lightning"]
		match variant:
			1:
				actor.deck = ["stone","pot","lightning"]
			2:
				actor.randomState = 17
			3:
				state.stones = []
				state.hand.clear()
				state.deck.reverse()
				state.randomState = 77
		actor.lastAction = {"kind":"cast","time":-1.0,"cardId":"intuition"}
		var snapshot: Dictionary = state.duplicate(true)
		engine.advance_opponents(state)
		var schedule: float = actor.nextActionAt
		snapshot.opponents[0].nextActionAt = schedule
		var waited: bool = schedule > state.time and snapshot == state
		check.call(waited,"the equipment window or redraw cooldown only advances scheduling (variant=%d)" % variant)
		if variant == 0 and waited:
			engine.advance_arena(state,schedule - state.time + engine.STEP)
			var delivered: bool = ally.pose not in ["fallen","rising","airborne"] and state.items.size() == 1
			delivered = delivered and actor.lastAction.get("cardId") == "shield" and actor.lastAction.get("kind") == "cast"
			check.call(delivered,
				"the preserved shield is delivered on the first eligible turn after recovery")
			if delivered:
				var landing_time: float = state.items[0].landsAt
				engine.advance_arena(state,landing_time - state.time + 0.25)
				var pickup: Dictionary = actor.get("latestThrow",{}).get("pickup",{})
				check.call(ally.shield and pickup.get("fighterId") == ally.id,
					"the recovered supporter actually picks up the shield")
	return true

func configure_equipment_window(fixture: Dictionary) -> void:
	var ally: Dictionary = fixture.ally
	ally.x = -1.0
	ally.y = 2.0
	ally.speed = 0.0
	ally.pose = "fallen"
	ally.poseUntil = fixture.state.time + 2.0
	var rival: Dictionary = fixture.enemies[0]
	rival.x = 4.5
	rival.y = 2.0
	rival.speed = 0.0
	for other: Dictionary in fixture.enemies.slice(1):
		other.hp = 0.0

func recovery_before_landing_allows_delivery() -> bool:
	var fixture := scenario(4207)
	if fixture.is_empty():
		return false
	configure_equipment_window(fixture)
	var state: Dictionary = fixture.state
	var ally: Dictionary = fixture.ally
	var actor: Dictionary = fixture.actor
	ally.pose = "rising"
	ally.poseUntil = state.time + engine.STEP
	give_inventory(fixture,["shield"],["blue","yellow","black"])
	engine.advance_opponents(state)
	var launched: bool = actor.lastAction.get("cardId") == "shield" and state.items.size() == 1
	check.call(launched,"the opponent can deliver this turn when recovery ends before landing")
	if launched:
		var landing: float = state.items[0].landsAt
		engine.advance_arena(state,landing - state.time + 0.25)
		check.call(ally.shield,"a supporter who recovers in flight picks up the shield")
	return true

func redundant_intuition_draws_known_card() -> bool:
	var fixture := scenario(4206)
	if fixture.is_empty():
		return false
	var actor: Dictionary = fixture.actor
	var state: Dictionary = fixture.state
	give_inventory(fixture,["intuition"],["blue"])
	var old_blue: int = actor.stones[0].id
	actor.deck = ["stone","lightning"]
	actor.knownUpcomingCount = 1
	engine.advance_opponents(state)
	check.call(actor.lastAction.get("kind") == "redraw" and actor.lastAction.get("cardId") == "intuition"
		and actor.hand.size() == 1 and actor.hand[0].cardId == "lightning"
		and actor.discard == ["intuition"] and actor.deck == ["stone"] and actor.knownUpcomingCount == 0,
		"redundant intuition can be exchanged to unlock the known lightning")
	var ids := stone_ids(actor)
	check.call(old_blue not in ids and ids.size() == 1 + int(engine.balance.redrawBonus)
		and actor.redrawAvailableAt > state.time,"the exchange replenishes stones and starts cooldown")
	return true

func hidden_inputs_do_not_choose_payment() -> bool:
	var reference: Array = []
	for variant in 4:
		var fixture := scenario(4203)
		if fixture.is_empty():
			return false
		var state: Dictionary = fixture.state
		var actor: Dictionary = fixture.actor
		var ally: Dictionary = fixture.ally
		var rival: Dictionary = fixture.enemies[0]
		ally.x = 1.0
		ally.y = 0.0
		ally.hp = 1.0
		rival.x = 0.0
		rival.y = 0.0
		rival.facing = 0.0
		rival.nextAttack = state.time
		give_inventory(fixture,["growth","lightning"],["red","green","black","yellow"])
		actor.deck = ["bloodlust","stone","bow"]
		actor.knownUpcomingCount = 1
		match variant:
			1:
				# The top (last) card is the only revealed card.
				actor.deck = ["stone","bloodlust","bow"]
			2:
				actor.randomState = 77
			3:
				state.hand = [{"id":state.hand[0].id,"cardId":"divine-wrath"}]
				state.deck.reverse()
				state.stones = []
				state.randomState = 99
		var ids: Array = stone_ids(actor)
		engine.advance_opponents(state)
		var action: Dictionary = actor.lastAction
		var retained: Array = stone_ids(actor)
		# Different RNG states can legitimately change replenishment after payment.
		var actual := [action.get("cardId"),action.get("target"),ids.filter(func(id): return id not in retained)]
		if variant == 0:
			reference = actual
			check.call(action.get("kind") == "cast" and not actual[2].is_empty(),
				"fairness fixture commits an actual payment")
		else:
			check.call(actual == reference,
				"hidden input variant %d leaves card, target and original stones spent unchanged" % variant)
	return true

func revealed_replacement_changes_payment() -> bool:
	for reveal_blue: bool in [false,true]:
		var fixture := scenario(4205)
		if fixture.is_empty():
			return false
		var actor: Dictionary = fixture.actor
		fixture.ally.hp = 1.0
		var next_card := "deliberate" if reveal_blue else "lightning"
		give_inventory(fixture,["growth"],["green","red","blue","black"])
		actor.deck = ["stone",next_card]
		actor.knownUpcomingCount = 1
		var red: int = actor.stones[1].id
		var blue: int = actor.stones[2].id
		engine.advance_opponents(fixture.state)
		var retained: Array = stone_ids(actor)
		check.call(actor.lastAction.get("cardId") == "growth" and actor.hand.size() == 1
			and actor.hand[0].cardId == next_card and (blue in retained) == reveal_blue
			and (red in retained) != reveal_blue,
			"changing the legally revealed replacement changes which original color survives payment (%s)" % next_card)
	return true

func deliberation_uses_only_the_revealed_offer() -> bool:
	var reference: Array = []
	for variant in 5:
		var fixture := scenario(4204)
		if fixture.is_empty():
			return false
		var actor: Dictionary = fixture.actor
		var ally: Dictionary = fixture.ally
		var state: Dictionary = fixture.state
		ally.hp = 1.0
		ally.y = 0.0
		fixture.enemies[0].y = 0.0
		fixture.enemies[0].x = -0.9
		fixture.enemies[0].nextAttack = state.time
		give_inventory(fixture,["deliberate"],["blue","green","red","black","yellow"])
		var offer: Array = ["lightning","growth","intuition"] if variant != 4 else ["lightning","bow","intuition"]
		var hidden: Array = ["stone","pot"] if variant == 1 else ["pot","stone"]
		var deck_order: Array = offer.duplicate()
		deck_order.reverse()
		actor.deck = hidden + deck_order
		if variant == 2:
			actor.randomState = 31337
		elif variant == 3:
			state.hand.clear()
			state.stones.clear()
			state.deck.reverse()
			state.randomState = 31337
		var previous_discard: Array = actor.discard.duplicate()
		engine.advance_opponents(state)
		var chosen: String = actor.hand[0].cardId if actor.hand.size() == 1 else ""
		var rejected: Array = offer.duplicate()
		rejected.erase(chosen)
		check.call(actor.lastAction.get("cardId") == "deliberate" and chosen in offer
			and actor.deck == hidden and actor.discard == previous_discard + ["deliberate"] + rejected,
			"deliberation takes one offered card and discards the spell and the rejected options (variant=%d)" % variant)
		var actual := [chosen,rejected]
		if variant == 0:
			reference = actual
			check.call(chosen == "growth","the reveal gives the endangered supporter a healing option")
		elif variant < 4:
			check.call(actual == reference,"the same reveal ignores hidden deck, RNG and player inventory changes")
		else:
			check.call(chosen != reference[0],"removing the healing card from the actual offer changes the choice")
		check.call(not state.has("pendingDeliberation") and state.status == "running",
			"opponent deliberation resolves without opening a player offer or pausing")
	return true

func stone_ids(actor: Dictionary) -> Array:
	return actor.stones.map(func(stone: Dictionary): return stone.id)
