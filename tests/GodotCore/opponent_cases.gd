extends SceneTree

const Core = preload("res://src/sim/arena/engine.gd")
var engine = Core.new()
var failures = 0
var checks = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func options(count: int) -> Dictionary:
	return {"supportedId": "fighter-0", "opponentCount": count, "difficulty": "hard"}

func _configuration() -> bool:
	var state = engine.create_arena(171)
	var original = state.duplicate(true)
	for change in [{"opponentCount": -1}, {"opponentCount": 7}, {"opponentCount": 0.5},
		{"supportedId": "unknown"}, {"difficulty": "other"}, {"seed": 123}]:
		var bad = options(3)
		bad.merge(change, true)
		check(not engine.configure_match(state, bad) and state == original, "atomic reject " + str(change))
	check(engine.configure_match(state, options(6)), "six configured")
	var ids: Dictionary = {}
	var supported = [state.supportedId]
	for actor in [state] + state.opponents:
		for entry in actor.hand + actor.stones:
			check(not ids.has(entry.id), "unique resource id")
			ids[entry.id] = true
	for actor in state.opponents:
		check(not supported.has(actor.supportedId), "different supporter")
		supported.append(actor.supportedId)
	check(state.fighters.size() == 7 and state.randomState == original.randomState, "world and player RNG")
	var preview = state.opponents.duplicate(true)
	check(engine.configure_match(state, options(6)) and state.opponents == preview, "repeat preview")
	check(engine.match_options(state) == options(6), "retry options")
	engine.toggle_arena(state)
	check(not engine.configure_match(state, options(0)), "reject running configuration")
	return true

func _long_game() -> bool:
	var a = engine.create_arena(272)
	engine.configure_match(a, options(6))
	var b = a.duplicate(true)
	engine.toggle_arena(a)
	engine.toggle_arena(b)
	var acted = false
	for second in range(ceili(engine.balance.matchDuration) + 30):
		engine.advance_arena(a, 1.0)
		for frame in range(10):
			engine.advance_arena(b, 0.1)
		# Fractional real-time carry is allowed to differ below step epsilon.
		var left = a.duplicate()
		var right = b.duplicate()
		left.erase("accumulator")
		right.erase("accumulator")
		check(left == right, "same checkpoint %d" % second)
		acted = acted or a.opponents.any(func(actor): return actor.lastAction.get("kind") == "cast")
		if a.status == "finished":
			break
	check(acted and a.status == "finished", "six NPCs cast and reach settlement")
	return true

func _actions() -> bool:
	var state = engine.create_arena(17)
	engine.configure_match(state, options(1))
	var actor: Dictionary = state.opponents[0]
	engine.toggle_arena(state)
	var original = state.duplicate(true)
	var hand_id = actor.hand[0].id
	actor.hand = [{"id": hand_id, "cardId": "deliberate"}]
	actor.stones = []
	for color in engine.COLORS:
		for i in range(5):
			actor.stones.append({"id": state.nextId, "color": color})
			state.nextId += 1
	var cost = engine.find_payment(actor, engine.cards.deliberate.cost)
	var before: int = actor.stones.size()
	actor.nextActionAt = 0
	engine.advance_opponents(state)
	check(actor.lastAction.get("cardId") == "deliberate" and actor.hand.size() == 1, "NPC resolves offer")
	check(actor.stones.size() == before - cost.size() + int(engine.balance.playStones), "cast pays cost")
	check(not state.has("pendingDeliberation") and state.status == "running", "player remains running")
	var ally = engine._card_fighter(state, {"fighterId": actor.supportedId})
	ally.hp = ally.maxHp
	actor.hand[0].cardId = "growth"
	actor.nextActionAt = 0
	var old_id = actor.hand[0].id
	engine.advance_opponents(state)
	check(actor.lastAction.kind == "redraw" and actor.hand[0].id != old_id and actor.redrawAvailableAt > state.time, "paid redraw fallback")
	for key in ["hand", "stones", "deck", "discard", "randomState", "status", "latestThrow"]:
		check(state.get(key) == original.get(key), "player isolated " + key)
	actor.nextActionAt = 0
	var saved = actor.duplicate(true)
	state.status = "paused"
	engine.advance_opponents(state)
	state.status = "running"
	state.pendingDeliberation = {}
	engine.advance_opponents(state)
	state.erase("pendingDeliberation")
	ally.hp = 0
	engine.advance_opponents(state)
	check(saved == actor, "paused, pending choice and dead supporter freeze turns")
	return true

func _catalog() -> bool:
	for card_id in engine.cards:
		var state = engine.create_arena(37)
		engine.configure_match(state, options(1))
		engine.toggle_arena(state)
		var actor: Dictionary = state.opponents[0]
		var ally = engine._card_fighter(state, {"fighterId": actor.supportedId})
		var rival: Dictionary = state.fighters[0]
		for fighter in state.fighters:
			if fighter.id != ally.id and fighter.id != rival.id:
				fighter.hp = 0.0
		ally.x = 0.0
		ally.y = 0.0
		ally.hp -= 1
		rival.x = 0.0
		rival.y = engine.throw_origin.y - 1.2
		var card: Dictionary = engine.cards[card_id]
		if card_id == "bloodlust":
			# The throw fixture puts the rival near the gate. For the buff,
			# give the supporter an actual melee opportunity during its duration.
			rival.y = ally.radius + rival.radius
			ally.facing = PI / 2.0
			ally.nextAttack = state.time
		if card.target == "ground" and not engine.throw_profiles[card_id].disposable:
			rival.x = -3.0
			rival.y = -1.0
		actor.hand = [{"id": actor.hand[0].id, "cardId": card_id}]
		for color in engine.COLORS:
			for i in range(8):
				actor.stones.append({"id": state.nextId, "color": color})
				state.nextId += 1
		actor.nextActionAt = 0
		var ally_hp: float = ally.hp
		engine.advance_opponents(state)
		check(actor.lastAction.get("kind") == "cast" and actor.lastAction.get("cardId") == card_id, "legal cast " + card_id)
		check(ally.hp >= ally_hp, "preserve supporter " + card_id)
		if card_id == "bloodlust":
			check(engine.has_buff(ally, "bloodlust"), "supporter receives the combat buff")
		if card.target == "trap":
			check(state.traps.size() == 1, "one trap placed " + card_id)
			var trap: Dictionary = state.traps[0]
			check(trap.kind == card_id and engine.distance(trap, rival) < 0.001 and trap.armedAt > state.time, "trap covers rival after arm delay")
		if card.target == "ground":
			check(state.items.size() == 1, "cast launches a world item " + card_id)
			var item: Dictionary = state.items[0]
			var aim: Dictionary = actor.lastAction.target
			check(engine.is_throwable_target(card, aim) and aim.x == item.toX and aim.y == item.toY, "legal launch point " + card_id)
			if not engine.throw_profiles[card_id].disposable:
				check(engine.distance(aim, ally) <= ally.radius + engine.balance.pickupGap, "aim within supporter pickup reach")
			check(item.casterId == actor.id and item.id == actor.latestThrow.itemId, "caster on item " + card_id)
			state.time = item.landsAt
			engine.advance_items(state)
			check(actor.latestThrow.has("impact") and not state.has("latestThrow"), "private impact " + card_id)
			if not engine.throw_profiles[card_id].disposable:
				check(actor.latestThrow.get("pickup", {}).get("fighterId") == ally.id, "supporter pickup " + card_id)
	return true

func _arm(state: Dictionary, owner: Dictionary, card_id: String) -> void:
	owner.hand = [{"id": owner.hand[0].id, "cardId": card_id}]
	for color in engine.COLORS:
		for i in range(6):
			owner.stones.append({"id": state.nextId, "color": color})
			state.nextId += 1

func _area_choices() -> bool:
	var state = engine.create_arena(51)
	engine.configure_match(state, options(1))
	engine.toggle_arena(state)
	var actor: Dictionary = state.opponents[0]
	var ally = engine._card_fighter(state, {"fighterId": actor.supportedId})
	var enemies = state.fighters.filter(func(f): return f.id != ally.id)
	ally.x = -2.0
	ally.y = 0.0
	for i in range(enemies.size()):
		# Four tempting enemies overlap the supporter, two form a safe cluster.
		enemies[i].x = -2.0 if i < 4 else 2.0
		enemies[i].y = 0.0
	_arm(state, actor, "divine-wrath")
	var before = state.fighters.duplicate(true)
	actor.nextActionAt = 0
	engine.advance_opponents(state)
	check(actor.lastAction.kind == "cast" and actor.lastAction.target.x == 2.0, "prefer safe area over larger friendly-fire cluster")
	for i in range(before.size()):
		var expected = engine.cards["divine-wrath"].damage if before[i].x == 2 else 0.0
		check(is_equal_approx(before[i].hp - state.fighters[i].hp, expected), "actual area victim " + before[i].id)
	_arm(state, actor, "divine-wrath")
	for enemy in enemies:
		enemy.x = ally.x
	actor.redrawAvailableAt = state.time + 5
	actor.nextActionAt = 0
	var snapshot = actor.duplicate(true)
	var world_id: int = state.nextId
	engine.advance_opponents(state)
	snapshot.nextActionAt = actor.nextActionAt
	check(actor == snapshot and state.nextId == world_id, "unsafe area, redraw on cooldown: no spending or RNG advance")
	_arm(state, actor, "lightning")
	actor.stones = []
	actor.nextActionAt = 0
	snapshot = actor.duplicate(true)
	var fighters = state.fighters.duplicate(true)
	engine.advance_opponents(state)
	snapshot.nextActionAt = actor.nextActionAt
	check(actor == snapshot and state.fighters == fighters, "unpaid cast leaves actor inventory and fighters intact")
	return true

func _throw_collision() -> bool:
	var state = engine.create_arena(72)
	engine.configure_match(state, options(1))
	engine.toggle_arena(state)
	var actor: Dictionary = state.opponents[0]
	for fighter in state.fighters:
		fighter.x = -3.0
		fighter.y = 0.0
	var rival: Dictionary = state.fighters[0]
	rival.x = 0.0
	rival.y = engine.throw_origin.y - 4.0
	_arm(state, state, "stone")
	_arm(state, actor, "stone")
	var aim = {"x": rival.x, "y": rival.y}
	var payment = engine.find_payment(state, engine.cards.stone.cost)
	check(engine.play_card(state, state.hand[0].id, aim, payment), "player launches first stone")
	actor.nextActionAt = 0
	engine.advance_opponents(state)
	check(state.items.size() == 2 and actor.lastAction.kind == "cast", "two concurrent throws")
	var player_id: int = state.latestThrow.itemId
	var npc_id: int = actor.latestThrow.itemId
	state.time = state.items[0].landsAt
	engine.advance_items(state)
	check(player_id != npc_id and state.latestThrow.impact.reason == "item" and state.latestThrow.impact.otherItemId == npc_id, "player impact identifies NPC item")
	check(actor.latestThrow.impact.reason == "item" and actor.latestThrow.impact.otherItemId == player_id, "NPC impact identifies player item")
	return true

func _deliberation_policy() -> bool:
	for wounded in [false, true]:
		var state = engine.create_arena(53)
		engine.configure_match(state, options(1))
		engine.toggle_arena(state)
		var actor: Dictionary = state.opponents[0]
		var ally = engine._card_fighter(state, {"fighterId": actor.supportedId})
		if wounded:
			ally.hp = 1.0
		_arm(state, actor, "deliberate")
		# Deck draws from the back. Both alternatives are affordable, with
		# the deliberately wrong choice first in each fixture.
		var offer = ["lightning", "growth"] if wounded else ["growth", "lightning"]
		actor.deck = [offer[0], offer[1], offer[0]]
		var preview = actor.duplicate(true)
		preview.merge({"status": "paused", "time": state.time, "fighters": state.fighters,
			"pendingDeliberation": {"candidates": offer}})
		var snapshot = preview.duplicate(true)
		check(engine.Policy.choose_offer(engine.ctx, preview, ally, offer) == 1, "choose situational candidate")
		check(preview == snapshot, "candidate evaluation preserves inventory, offer, fighters and RNG")
		preview.stones = []
		check(engine.Policy.choose_offer(engine.ctx, preview, ally, ["divine-wrath", "stone"]) == 1,
			"without payment prefer the candidate needing fewer additional stones")
		actor.nextActionAt = 0
		engine.advance_opponents(state)
		check(actor.lastAction.cardId == "deliberate" and actor.hand[0].cardId == offer[1],
			"deliberation keeps healing when wounded, damage when healthy")
	return true

func _rewards() -> bool:
	var state = engine.create_arena(91)
	engine.configure_match(state, options(6))
	var actor: Dictionary = state.opponents[0]
	var killer = engine._card_fighter(state, {"fighterId": actor.supportedId})
	killer.hp = 0
	var victim = engine._card_fighter(state, {"fighterId": state.opponents[1].supportedId})
	var old_stones: int = actor.stones.size()
	var player_stones: Array = state.stones.duplicate(true)
	engine.apply_health_damage(state, victim, victim.hp, killer.id)
	check(actor.stones.size() == old_stones + int(engine.balance.killReward), "delayed kill reward belongs to caster's wizard")
	check(state.stones == player_stones and state.supportKillRewardStones == 0, "NPC reward isolated")
	return true

func _run() -> void:
	if "--self-test-failure" in OS.get_cmdline_user_args():
		check(false, "intentional runner failure")
	else:
		for test in [_configuration, _actions, _long_game, _catalog, _area_choices, _throw_collision, _rewards, _deliberation_policy]:
			check(test.call() == true, "completed " + str(test))
	print("Opponent cases: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
