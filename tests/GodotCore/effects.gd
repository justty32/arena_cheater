extends RefCounted

const DT: float = 1.0 / 30.0
var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [area_geometry, area_transactions, area_rejections, dung_timing, dung_refresh_and_lethal_tick,
		root_pickup_windup_and_defense, rooted_control_and_regeneration]

func _setup(id: String, colors: Array) -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	state.hand = [{"id": state.nextId, "cardId": id}]
	state.nextId += 1
	state.stones.clear()
	for color in colors:
		state.stones.append({"id": state.nextId, "color": color})
		state.nextId += 1
	for fighter in state.fighters:
		fighter.merge({"x": 5.0, "y": 0.0, "speed": 0.0, "nextAttack": INF}, true)
	return state

func _play(state: Dictionary, target: Dictionary) -> bool:
	var card: Dictionary = state.hand[0]
	return engine.play_card(state, card.id, target, engine.find_payment(state, engine.cards[card.cardId].cost))

func area_geometry() -> bool:
	var state = _setup("lightning-rain", ["red"])
	var card: Dictionary = engine.cards["lightning-rain"]
	state.fighters[0].x = card.areaRadius
	state.fighters[1].x = card.areaRadius + 0.00001
	state.fighters[1].radius = 2.0
	state.fighters[2].x = 0.0
	state.fighters[2].hp = 0.0
	var target = {"x": 0.0, "y": 0.0}
	test.equal(engine.area_spell_targets(state.fighters, card, target), [state.fighters[0]], "center-based area includes edge and skips corpses")
	test.equal(engine.area_spell_targets(state.fighters, engine.cards.sword, target), [], "non-area card")
	return true

func area_transactions() -> bool:
	var state = _setup("lightning-rain", ["red", "red", "red", "red"])
	var first: Dictionary = state.fighters[0]
	var second: Dictionary = state.fighters[1]
	var card: Dictionary = engine.cards["lightning-rain"]
	first.merge({"x": 0.0, "shield": true, "parryUntil": 10.0}, true)
	second.merge({"x": 1.0, "shield": true, "parryUntil": 10.0}, true)
	var stamina = [first.stamina, second.stamina]
	test.check(_play(state, {"x": 0.0, "y": 0.0}), "lightning rain hits immediately")
	test.equal([first.hp, second.hp], [first.maxHp - card.damage, second.maxHp - card.damage], "damages both centers")
	test.equal([first.stamina, second.stamina], stamina, "bypasses physical defense")
	test.equal(state.items, [], "no item delivery")
	test.equal(state.arrows, [], "no arrow")
	test.equal(state.discard, [card.id], "single card transaction")
	test.equal(state.hand.size(), 1, "replacement card")
	test.equal(state.stones.size(), 3 + engine.balance.playStones, "single payment")

	state = _setup("lightning-rain", ["red"])
	state.fighters[0].merge({"x": 0.0, "y": engine.arena_radius - 0.5}, true)
	engine.toggle_arena(state)
	test.check(_play(state, {"x": 0.0, "y": engine.arena_radius}), "edge-centered paused cast")
	var before: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 20.0)
	test.equal(state, before, "area effect freezes on pause")
	engine.toggle_arena(state)
	engine.advance_arena(state, 2.0)
	test.check(state.effects.all(func(effect): return effect.kind != "area"), "area effect expires after resume")

	card = engine.cards["divine-wrath"]
	state = _setup(card.id, ["red", "red", "red", "red"])
	state.fighters = state.fighters.slice(0, 2)
	for fighter in state.fighters:
		fighter.x = 0.0
		fighter.hp = card.damage
	state.fighters[1].x = card.areaRadius
	test.check(_play(state, {"x": 0.0, "y": 0.0}), "larger blast hits both fighters")
	test.check(state.fighters.all(func(fighter): return fighter.hp == 0 and fighter.buffs.is_empty()), "both die without fury")
	test.equal(state.supportKillRewardStones, 0, "no attributed area kill rewards")
	engine.advance_arena(state, DT)
	test.equal(state.resultReason, "draw", "all dead resolves draw")
	return true

func area_rejections() -> bool:
	for target in [{"x": 0.0, "y": 0.0}, {"x": INF, "y": 0.0}, {"x": NAN, "y": 0.0},
			{"x": 0.0, "y": engine.arena_radius + 0.00001}]:
		var state = _setup("lightning-rain", ["red"])
		var before: Dictionary = state.duplicate(true)
		test.check(not _play(state, target), "reject invalid or empty area")
		test.equal(state, before, "area rejection is atomic")
	for phase in ["ready", "finished", "survivor", "timeout"]:
		var state = _setup("lightning-rain", ["red"])
		state.fighters[0].x = 0.0
		match phase:
			"timeout":
				state.time = engine.balance.matchDuration
			"survivor":
				for other in state.fighters.slice(1):
					other.hp = 0.0
			_:
				state.status = phase
		var before: Dictionary = state.duplicate(true)
		test.check(not _play(state, {"x": 0.0, "y": 0.0}), "reject area in phase " + phase)
		test.equal(state, before, "phase rejection is atomic")
	return true

func _dung() -> Dictionary:
	var state = _setup("dung", ["black"])
	state.fighters = state.fighters.slice(0, 2)
	state.fighters[0].merge({"x": 0.0, "y": 4.0}, true)
	state.fighters[1].merge({"x": -6.0, "y": 3.0}, true)
	return state

func dung_timing() -> bool:
	var state = _dung()
	var target: Dictionary = state.fighters[0]
	var other: Dictionary = state.fighters[1]
	var hp: float = target.hp
	var base: float = engine.attack_damage(target)
	target.merge({"shield": true, "facing": PI / 2.0, "parryUntil": 2.0, "pose": "hit", "poseUntil": 2.0}, true)
	test.check(_play(state, {"x": 0.0, "y": 3.0}), "dung launched")
	engine.advance_arena(state, 0.75)
	hp -= engine.balance.throwDungDamage
	test.equal(target.hp, hp, "dung bypasses defense")
	test.equal(target.parryUntil, 2.0, "dung does not spend parry")
	test.equal(target.shield, true, "dung does not break shield")
	test.equal(state.items, [], "dung discarded at impact")
	test.near(target.maxStamina, target.baseMaxStamina * engine.balance.weaknessStamina, "weakness stamina cap")
	test.near(engine.attack_damage(target), base * engine.balance.weaknessAttack, "weakness attack penalty")
	engine.toggle_arena(state)
	var frozen: Dictionary = state.duplicate(true)
	engine.advance_arena(state, 10.0)
	test.equal(state, frozen, "pause freezes scheduled ticks")
	engine.toggle_arena(state)
	var tick_count: int = int(engine.balance.dungDuration / engine.balance.dungInterval)
	var end: float = target.dungDamage.until
	for index in range(tick_count):
		var next_tick: float = target.dungDamage.nextTickAt
		engine.advance_arena(state, next_tick - state.time + DT)
		test.equal(target.hp, hp - (index + 1) * engine.balance.dungDamage, "tick %d damages only target" % index)
		test.equal(other.hp, other.maxHp, "unaffected fighter")
	engine.advance_arena(state, maxf(DT, end - state.time + DT))
	test.equal(target.get("dungDamage"), null, "no extra tick")
	test.equal(target.maxStamina, target.baseMaxStamina, "stamina cap restored")
	test.near(engine.attack_damage(target), base, "attack restored")
	return true

func dung_refresh_and_lethal_tick() -> bool:
	var state = _dung()
	var target: Dictionary = state.fighters[0]
	var duration: float = engine.balance.dungDuration
	target.buffs = [{"kind": "weakness", "until": duration * 3.0}]
	engine.apply_dung_status(state, target)
	engine.advance_arena(state, engine.balance.dungInterval * 2.4)
	var next_tick: float = target.dungDamage.nextTickAt
	engine.apply_dung_status(state, target)
	test.near(target.dungDamage.nextTickAt, next_tick, "refresh preserves tick cadence")
	test.near(target.dungDamage.until, state.time + duration, "refresh duration")
	test.equal(target.buffs, [{"kind": "weakness", "until": duration * 3.0}], "longer weakness is preserved")
	test.near(target.maxStamina, target.baseMaxStamina * engine.balance.weaknessStamina, "weakness cap does not stack")
	target.stamina = 2.0
	engine.sync_stamina(target, duration * 3.0 + DT)
	test.near(target.stamina, 2.0, "expiry does not grant free stamina")

	state = _dung()
	target = state.fighters[0]
	var other: Dictionary = state.fighters[1]
	target.hp = engine.balance.throwDungDamage + engine.balance.dungDamage
	state.supportedId = other.id
	test.check(_play(state, {"x": 0.0, "y": 3.0}), "final dung launched")
	other.hp = 0.0
	engine.advance_arena(state, 0.2)
	test.equal(state.status, "running", "waits for final flight")
	engine.advance_arena(state, 0.55)
	test.equal(target.hp, engine.balance.dungDamage, "impact is not yet lethal")
	test.equal(state.status, "running", "waits for lethal tick")
	engine.advance_arena(state, engine.balance.dungInterval)
	test.equal(state.resultReason, "draw", "lethal delayed tick settles draw")
	test.equal(target.get("dungDamage"), null, "death clears pending ticks")
	test.equal(state.supportKillRewardStones, 0, "no attributed dung kill rewards")
	return true

func _root_pair() -> Dictionary:
	var state = _setup("lightning", ["red"])
	state.fighters = state.fighters.slice(0, 2)
	state.fighters[0].merge({"x": 0.0, "rootedUntil": engine.balance.trapRoot, "nextAttack": 0.0, "facing": 0.0}, true)
	state.fighters[1].merge({"x": 1.0, "facing": PI}, true)
	return state

func root_pickup_windup_and_defense() -> bool:
	var state = _root_pair()
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	b.x = 5.0
	state.items = [{"id": 900, "weapon": "sword", "x": 2.0, "y": 0.0, "fromX": 2.0, "fromY": 0.0,
		"toX": 2.0, "toY": 0.0, "launched": 0.0, "landsAt": 0.0, "landed": true}]
	engine.act(state, a, 0.1)
	test.equal(a.x, 0.0, "rooted fighter does not chase equipment")
	engine.advance_items(state)
	test.equal(a.weapon, "fists", "equipment remains out of reach")
	state.items[0].x = 0.1
	engine.advance_items(state)
	test.equal(a.weapon, "sword", "root does not prevent pickup in reach")

	state = _root_pair()
	a = state.fighters[0]
	b = state.fighters[1]
	a.erase("rootedUntil")
	engine.act(state, a, DT)
	test.equal(a.pose, "attack", "prepares attack before rooted")
	a.rootedUntil = state.time + engine.balance.trapRoot
	state.time = a.poseUntil
	engine.act(state, a, DT)
	test.check(b.hp < b.maxHp, "root does not cancel prepared attack")

	state = _root_pair()
	a = state.fighters[0]
	b = state.fighters[1]
	engine.equip(a, "shield")
	var stamina: float = a.stamina
	engine.damage_fighter(state, a, 20.0, b)
	test.near(a.hp, a.maxHp - 20.0 * engine.balance.blockMultiplier, "rooted shield block")
	test.near(a.stamina, stamina - engine.balance.blockStamina, "block stamina")
	a.merge({"pose": "idle", "poseUntil": 0.0}, true)
	b.merge({"pose": "attack", "poseUntil": 0.1, "targetId": a.id}, true)
	engine.act(state, a, DT)
	test.equal(a.pose, "parry", "rooted automatic parry")
	var hp: float = a.hp
	stamina = a.stamina
	engine.damage_fighter(state, a, 20.0, b)
	test.near(a.hp, hp, "rooted parry negates damage")
	test.near(a.stamina, stamina - engine.balance.parryStamina, "parry stamina")
	return true

func rooted_control_and_regeneration() -> bool:
	var state = _root_pair()
	var actor: Dictionary = state.fighters[0]
	var other: Dictionary = state.fighters[1]
	var root_end: float = actor.rootedUntil
	engine.damage_fighter(state, actor, 10.0, other, other, true)
	test.equal(actor.pose, "airborne", "root permits knockback")
	state.time = engine.balance.airborneDuration * 0.5
	engine.act(state, actor, DT)
	test.check(actor.x < 0.0, "knockback moves rooted actor")
	test.equal(actor.rootedUntil, root_end, "knockback does not reset root")
	state.time = engine.balance.airborneDuration + DT
	engine.act(state, actor, DT)
	test.equal(actor.pose, "fallen", "fallen during root")
	state.time = actor.poseUntil + DT
	engine.act(state, actor, DT)
	test.equal(actor.pose, "rising", "rising during root")
	state.time = actor.poseUntil + DT
	actor.rootedUntil = state.time + 1.0
	actor.speed = engine.balance.wolfSpeed
	other.x = 5.0
	var position: float = actor.x
	engine.act(state, actor, DT)
	test.equal(actor.x, position, "root still prevents movement after rising")
	state.time = actor.rootedUntil
	engine.act(state, actor, DT)
	test.check(actor.x > position, "chase resumes on expiry")
	return true
