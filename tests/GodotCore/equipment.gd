extends RefCounted

var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [hand_slots, pickup_priority, shield_defense, club_hits, bow_volley, arrow_path,
		last_arrow, throw_preview_and_feedback, crossing_deliveries, mixed_contacts, throw_range,
		melee_surface_ranges, bow_center_range, weapon_stamina_thresholds, fallen_recovery,
		melee_windups, v3_damage, control_deadlines, weakness_refresh, flight_intervals,
		paid_equipment, contacts_after_death, final_deliveries, feedback_lifetime, feedback_outcomes]

func _pair() -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	state.fighters = state.fighters.slice(0, 2)
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	a.merge({"x": 0.0, "y": 0.0, "facing": 0.0, "targetId": b.id}, true)
	b.merge({"x": 1.0, "y": 0.0, "facing": PI, "targetId": a.id}, true)
	return state

func _flight(id: int, kind: String, x: float, y: float, tx: float, ty: float) -> Dictionary:
	return {"id": id, "weapon": kind, "x": x, "y": y, "fromX": x, "fromY": y,
		"toX": tx, "toY": ty, "launched": 0.0, "landsAt": 1.0, "landed": false}

func hand_slots() -> bool:
	for weapon in ["sword", "spear", "hatchet"]:
		for order in [[weapon, "shield"], ["shield", weapon]]:
			var f: Dictionary = _pair().fighters[0]
			for item in order:
				engine.equip(f, item)
			test.equal(f.weapon, weapon, "one-handed weapon in either order")
			test.check(f.shield, "shield slot filled")
			for conflict in ["hatchet", "club", "bow"]:
				test.check(not engine.can_equip(f, conflict), "occupied slot rejects " + conflict)
				engine.equip(f, conflict)
				test.equal(f.weapon, weapon, "rejected equip keeps original weapon")
	for weapon in ["club", "bow"]:
		var s = _pair()
		var wielder: Dictionary = s.fighters[0]
		var shielded: Dictionary = s.fighters[1]
		engine.equip(wielder, weapon)
		engine.equip(wielder, "shield")
		engine.equip(shielded, "shield")
		engine.equip(shielded, weapon)
		test.check(not wielder.shield and shielded.weapon == "fists", "two-handed conflict in either order")
		test.equal(wielder.ammo, 3 if weapon == "bow" else 0, "starting ammo")
		test.equal(wielder.durability, 2 if weapon == "club" else 0, "starting durability")
	return true

func pickup_priority() -> bool:
	for far_x in [0.2, 0.5]:
		var s = _pair()
		var first: Dictionary = s.fighters[0]
		var second: Dictionary = s.fighters[1]
		first.x = -0.2
		second.x = far_x
		s.fighters.reverse()
		var ground = _flight(800, "sword", 0, 0, 0, 0)
		ground.landed = true
		s.items = [ground]
		engine.advance_items(s)
		test.equal(first.weapon, "sword", "nearest eligible wins, ID breaks tie")
		test.equal(second.weapon, "fists", "single pickup")
		test.check(s.items.is_empty(), "picked up item removed")
		engine.equip(second, "shield")
		ground.weapon = "bow"
		s.items = [ground]
		engine.advance_items(s)
		test.equal(s.items.size(), 1, "incompatible equipment stays on ground")
		second.shield = false
		ground.x = 6.0
		engine.advance_items(s)
		test.equal(s.items.size(), 1, "distant equipment stays on ground")
	return true

func shield_defense() -> bool:
	# facing, initial stamina, parry deadline, damage scale, spend, shield survives
	for row in [[PI, 10, 0, 0.5, 0.5, false], [PI, 10, 1, 0, 1, true],
			[PI / 2, 10, 0, 1, 0, true], [0, 10, 0, 1.2, 0, true], [PI, 0.25, 0, 1, 0, true]]:
		var s = _pair()
		var a: Dictionary = s.fighters[0]
		var b: Dictionary = s.fighters[1]
		engine.equip(a, "hatchet")
		engine.equip(b, "shield")
		b.facing = row[0]
		b.stamina = row[1]
		b.parryUntil = row[2]
		var raw: float = engine.attack_damage(a)
		engine.hit(s, a)
		test.near(b.maxHp - b.hp, raw * row[3], "directional hatchet damage")
		test.near(b.stamina, row[1] - row[4], "block/parry stamina")
		test.equal(b.shield, row[5], "only a melee hatchet ordinary block breaks shield")
		if row[2] > 0:
			test.equal(a.pose, "hit", "parry interrupts attacker")
	return true

func club_hits() -> bool:
	var s = _pair()
	var a: Dictionary = s.fighters[0]
	var b: Dictionary = s.fighters[1]
	engine.equip(a, "club")
	b.x = 4.0
	engine.hit(s, a)
	test.equal(a.durability, 2, "miss preserves club")
	b.x = 1.0
	engine.equip(b, "shield")
	b.parryUntil = 1.0
	engine.hit(s, a)
	test.equal(a.durability, 2, "parry preserves club")
	test.equal(b.hp, b.maxHp, "parry prevents damage")
	a.species = "elephant"
	engine.hit(s, a)
	test.near(b.maxHp - b.hp, (a.attack + 3 + 2) / 2.0, "blocked elephant club includes species bonus")
	test.equal(a.durability, 1, "damaging block consumes durability")
	test.equal(b.pose, "airborne", "block still allows launch")
	engine.hit(s, a)
	test.equal(a.durability, 0, "second connected hit breaks club")
	test.equal(a.weapon, "fists", "broken club releases hands")
	for stage in [[0.2, "airborne"], [0.36, "fallen"], [2.65, "rising"], [3.0, "idle"]]:
		s.time = stage[0]
		engine.advance_control(s, b)
		test.equal(b.pose, stage[1], "knockback recovery at %s" % stage[0])
	test.check(b.x > 1 and b.x + b.radius <= 7.5, "knockback displacement inside arena")
	return true

func bow_volley() -> bool:
	var s = _pair()
	var a: Dictionary = s.fighters[0]
	var b: Dictionary = s.fighters[1]
	b.x = 4.0
	engine.equip(a, "bow")
	a.buffs.append({"kind": "fury", "until": 8.0})
	for i in range(4):
		engine.fire_arrow(s, a)
	test.equal(s.arrows.size(), 3, "three shots and no fourth")
	test.equal(a.ammo, 0, "all arrows expended")
	test.equal(a.weapon, "fists", "last shot releases bow")
	test.equal(b.hp, b.maxHp, "launch alone deals no damage")
	a.buffs.clear()
	a.attack = 1
	s.time = 0.4
	engine.advance_arrows(s, 0.4)
	test.near(b.maxHp - b.hp, 15, "all arrows keep launch damage")
	test.check(s.arrows.is_empty(), "impacted arrows removed")
	return true

func arrow_path() -> bool:
	var s = _pair()
	var a: Dictionary = s.fighters[0]
	var b: Dictionary = s.fighters[1]
	b.x = 4.0
	var blocker: Dictionary = b.duplicate(true)
	blocker.id = "blocker"
	blocker.x = 2.0
	engine.equip(blocker, "shield")
	s.fighters.append(blocker)
	engine.equip(a, "bow")
	a.ammo = 1
	engine.fire_arrow(s, a)
	var damage: float = s.arrows[0].damage
	engine.equip(a, "hatchet")
	a.x = 6.0
	s.time = 0.5
	engine.advance_arrows(s, 0.5)
	test.equal(b.hp, b.maxHp, "near blocker intercepts first")
	test.near(blocker.maxHp - blocker.hp, damage / 2.0, "arrow defense uses flight direction")
	test.near(blocker.maxStamina - blocker.stamina, 0.5, "blocked arrow costs stamina")
	test.check(blocker.shield, "archer's replacement hatchet cannot break shield")
	return true

func last_arrow() -> bool:
	var s = _pair()
	var a: Dictionary = s.fighters[0]
	var b: Dictionary = s.fighters[1]
	b.x = 4.0
	b.hp = 1
	engine.equip(a, "bow")
	engine.fire_arrow(s, a)
	a.hp = 0
	a.pose = "dead"
	engine.toggle_arena(s)
	var paused = s.duplicate(true)
	engine.advance_arena(s, 2)
	test.deep_equal(s, paused, "paused last flight")
	engine.toggle_arena(s)
	engine.advance_arena(s, 1.0 / 30)
	test.equal(s.status, "running", "last arrow keeps match open")
	engine.advance_arena(s, 1)
	test.equal(b.hp, 0, "dead owner's shot can kill")
	test.equal(s.resultReason, "draw", "last arrow draw")
	test.check(s.status == "finished" and s.get("winnerId") == null, "draw has no winner")
	return true

func throw_preview_and_feedback() -> bool:
	var s = _pair()
	var near_fighter: Dictionary = s.fighters[0]
	var far_fighter: Dictionary = s.fighters[1]
	near_fighter.merge({"x": -0.15, "y": 4.0, "radius": 0.4}, true)
	far_fighter.merge({"x": 0.15, "y": 4.0, "radius": 0.4}, true)
	s.fighters.reverse()
	var aim = {"x": 0.0, "y": 0.0}
	var before = s.duplicate(true)
	test.check(is_same(engine.preview_throw_contact(engine.cards.sword, aim, s.fighters), near_fighter), "preview equal times ordered by id")
	test.deep_equal(s, before, "preview is pure")
	var opposite: Array = s.fighters.duplicate()
	opposite.reverse()
	test.check(is_same(engine.preview_throw_contact(engine.cards.sword, aim, opposite), near_fighter), "opposite enumeration gives identical first contact")
	far_fighter.y = 1.0
	near_fighter.facing = -PI / 2
	s.items = [_flight(900, "sword", 0, 7.5, 0, 0)]
	s.latestThrow = {"itemId": 900, "handCardId": 800, "itemKind": "sword", "launchedAt": 0}
	s.time = 1
	engine.advance_items(s)
	var feedback: Dictionary = s.latestThrow
	test.equal(feedback.impact.reason, "fighter", "swept contact reason")
	test.equal(feedback.impact.fighterId, near_fighter.id, "first body intercepts")
	test.near(feedback.impact.damage, 1.2, "feedback preserves back-hit damage")
	test.equal(feedback.pickup, {"at": 1, "fighterId": near_fighter.id}, "same tick pickup tracked")
	test.check(feedback.impact.at < feedback.pickup.at, "impact precedes pickup")
	test.equal(far_fighter.hp, far_fighter.maxHp, "far body untouched")
	test.equal(near_fighter.weapon, "sword", "interceptor equips landed sword")
	test.check(s.items.is_empty(), "sword removed after pickup")
	return true

func crossing_deliveries() -> bool:
	for simultaneous in [true, false]:
		var s = _pair()
		s.fighters.clear()
		s.items = [_flight(900, "sword", -1, 0, 1, 0),
			_flight(901, "shield", 0, -1 if simultaneous else -2, 0, 1 if simultaneous else 0)]
		s.time = 0.8
		engine.advance_items(s)
		test.equal(s.items.size(), 2, "both deliveries retained")
		for item in s.items:
			test.equal(item.landed, simultaneous, "paths must overlap in time")
			if simultaneous:
				test.check(engine.hypot2(item.x, item.y) < 0.23, "contact between sampled endpoints")
	return true

func mixed_contacts() -> bool:
	for early_body in [true, false]:
		var s = _pair()
		var target: Dictionary = s.fighters[0]
		s.fighters = [target]
		target.x = -0.8 if early_body else 1.0
		target.facing = 0.0
		target.weapon = "club"
		s.items = [_flight(900, "sword", -2, 0, 2, 0), _flight(901, "shield", 0, -2, 0, 2)]
		s.latestThrow = {"itemId": 900, "handCardId": 800, "itemKind": "sword", "launchedAt": 0}
		s.time = 1
		engine.advance_items(s)
		test.near(target.maxHp - target.hp, 1.2 if early_body else 0.0, "earliest mixed collision wins")
		test.equal(s.latestThrow.impact.reason, "fighter" if early_body else "item", "feedback identifies collision")
		if not early_body:
			test.equal(s.latestThrow.impact.otherItemId, 901, "colliding item ID")
	return true

func throw_range() -> bool:
	for row in [["stone", 5, [901]], ["pot", 2, [901, 902]], ["dung", 5, [901]]]:
		var s = _pair()
		s.hand = [{"id": 900, "cardId": row[0]}]
		s.stones = [{"id": 901, "color": "black"}, {"id": 902, "color": "blue"}]
		for f in s.fighters:
			f.x = 6.0
			f.y = 3.0
		var before = s.duplicate(true)
		var outside = {"x": 0, "y": 7.5 - row[1] - 0.01}
		test.equal(engine.validate_card_play(s, 900, outside, row[2]), {"ok": false, "reason": "out-of-range"}, "range rejection")
		test.check(not engine.play_card(s, 900, outside, row[2]), "reject before spending")
		test.deep_equal(s, before, "out-of-range transaction leaves full state intact")
		test.check(engine.play_card(s, 900, {"x": 0, "y": 7.5 - row[1]}, row[2]), "exact maximum range succeeds")
		s.time = 1
		engine.advance_items(s)
		test.check(s.items.is_empty() and s.latestThrow.impact.reason == "ground", "disposable removed on landing")
		test.deep_equal(s.fighters, before.fighters, "uncontested disposable never equips")
	return true

func _ready_pair(weapon: String) -> Dictionary:
	var s = _pair()
	var a: Dictionary = s.fighters[0]
	a.nextAttack = 0
	a.lastAttack = 0
	engine.equip(a, weapon)
	return s

func melee_surface_ranges() -> bool:
	for weapon in ["sword", "spear", "hatchet", "club"]:
		for radius in [0.2, 0.6]:
			for offset in [0.0, 0.001]:
				var s = _ready_pair(weapon)
				var a: Dictionary = s.fighters[0]
				var b: Dictionary = s.fighters[1]
				a.radius = radius
				b.x = a.radius + b.radius + engine.balance[weapon + "StartGap"] + offset
				engine.act(s, a, 0)
				test.equal(a.pose, "attack" if offset == 0 else "walk", "%s start gap, radius %s offset %s" % [weapon, radius, offset])
				b.x = a.radius + b.radius + engine.balance[weapon + "HitGap"] + offset
				engine.hit(s, a)
				test.equal(b.hp < b.maxHp, offset == 0, "%s hit gap, radius %s offset %s" % [weapon, radius, offset])
	return true

func bow_center_range() -> bool:
	for offset in [0.0, 0.001]:
		var s = _ready_pair("bow")
		s.fighters[1].x = engine.balance.bowCenterReach + offset
		engine.act(s, s.fighters[0], 0)
		test.equal(s.fighters[0].pose, "attack" if offset == 0 else "walk", "bow center reach + %s" % offset)
	return true

func weapon_stamina_thresholds() -> bool:
	for weapon in ["fists", "sword", "spear", "hatchet", "club", "bow"]:
		var cost = 1.5 if weapon == "hatchet" else (2.0 if weapon == "club" else 1.0)
		for offset in [-0.01, 0.0]:
			var s = _ready_pair(weapon)
			var a: Dictionary = s.fighters[0]
			a.stamina = cost + offset
			engine.act(s, a, 1.0 / 30)
			test.equal(a.pose, "attack" if offset == 0 else "idle", weapon + " stamina gate")
			test.near(a.stamina, 0 if offset == 0 else cost + offset, weapon + " exact spend")
	return true

func fallen_recovery() -> bool:
	var s = _ready_pair("fists")
	var a: Dictionary = s.fighters[0]
	a.stamina = 0
	s.fighters[1].x = 4
	engine.act(s, a, 0.1)
	test.check(a.pose == "walk" and a.x > 0, "empty stamina allows movement")
	a.pose = "fallen"
	a.poseUntil = 10
	a.lastAttack = 0
	a.lastMoved = 0
	for row in [[1.999, 0], [2, 0.1], [2.499, 0.2], [2.5, 0.4]]:
		s.time = row[0]
		engine.act(s, a, 0.1)
		test.near(a.stamina, row[1], "fallen stamina at %s" % s.time)
		test.equal(a.pose, "fallen", "recovery does not clear control")
	return true

func melee_windups() -> bool:
	var spear = _ready_pair("spear")
	var sword = _ready_pair("sword")
	for s in [spear, sword]:
		s.fighters[1].x = s.fighters[0].radius + s.fighters[1].radius + 0.9
		engine.act(s, s.fighters[0], 1.0 / 30)
	test.equal(spear.fighters[0].pose, "attack", "spear starts at 0.9 surface gap")
	test.equal(spear.fighters[1].hp, spear.fighters[1].maxHp, "windup precedes damage")
	test.equal(sword.fighters[0].pose, "walk", "sword must approach")
	sword.fighters[1].x = sword.fighters[0].x + sword.fighters[0].radius + sword.fighters[1].radius + 0.3
	engine.act(sword, sword.fighters[0], 1.0 / 30)
	test.equal(sword.fighters[0].pose, "attack", "sword starts in reach")
	var a: Dictionary = spear.fighters[0]
	var b: Dictionary = sword.fighters[0]
	test.check(a.poseUntil < b.poseUntil and a.nextAttack < b.nextAttack, "spear has shorter windup and cooldown")
	test.near(a.stamina, b.stamina, "spear and sword spend equal stamina")
	var retreat = spear.duplicate(true)
	retreat.fighters[1].x += 1
	retreat.time = retreat.fighters[0].poseUntil
	engine.act(retreat, retreat.fighters[0], 1.0 / 30)
	test.equal(retreat.fighters[1].hp, retreat.fighters[1].maxHp, "retreat during spear windup avoids damage")
	test.equal(retreat.fighters[0].pose, "walk", "miss resumes pursuit")
	for s in [spear, sword]:
		s.time = s.fighters[0].poseUntil
		engine.act(s, s.fighters[0], 1.0 / 30)
	test.check(spear.fighters[1].hp < spear.fighters[1].maxHp, "spear hits at long reach")
	test.near(spear.fighters[1].hp, sword.fighters[1].hp, "equal damage from both hits")
	var hatchet = _ready_pair("hatchet")
	var club = _ready_pair("club")
	hatchet.fighters[0].stamina = 1.5
	for s in [hatchet, club]:
		engine.act(s, s.fighters[0], 1.0 / 30)
	test.near(hatchet.fighters[0].stamina, 0, "hatchet spends 1.5")
	test.check(hatchet.fighters[0].poseUntil < club.fighters[0].poseUntil and hatchet.fighters[0].nextAttack < club.fighters[0].nextAttack, "hatchet cadence faster than club")
	hatchet.fighters[1].x = hatchet.fighters[0].radius + hatchet.fighters[1].radius + 0.75
	hatchet.time = hatchet.fighters[0].poseUntil
	engine.act(hatchet, hatchet.fighters[0], 1.0 / 30)
	test.equal(hatchet.fighters[1].hp, hatchet.fighters[1].maxHp, "hatchet misses after retreat")
	return true

func v3_damage() -> bool:
	var s: Dictionary = engine.create_arena(1)
	var bare = [1, 2, 1, 1, 1, 1, 1]
	for i in range(bare.size()):
		test.near(engine.attack_damage(s.fighters[i]), bare[i], "base damage " + s.fighters[i].species)
	var elephant: Dictionary = s.fighters[2]
	for row in [["fists", 1], ["shield", 1], ["sword", 2], ["spear", 2], ["hatchet", 3], ["club", 6], ["bow", 2]]:
		elephant.weapon = row[0]
		test.near(engine.attack_damage(elephant), row[1], "elephant " + row[0])
	s.fighters[1].weapon = "club"
	test.near(engine.attack_damage(s.fighters[1]), 5, "bear has no elephant bonus")
	var wolf: Dictionary = s.fighters[0]
	wolf.weapon = "sword"
	for kind in ["fury", "weakness", "bloodlust"]:
		wolf.buffs.append({"kind": kind, "until": 5})
	test.near(engine.attack_damage(wolf), 5.75, "add fury, apply weakness, add bloodlust")
	wolf.weapon = "bow"
	wolf.ammo = 3
	engine.fire_arrow(s, wolf)
	wolf.buffs.clear()
	test.near(s.arrows[0].damage, 5.75, "fractional arrow launch snapshot")
	var bull: Dictionary = s.fighters[3]
	test.near(bull.stamina, 12, "bull starting stamina")
	test.near(engine.balance.clubStaminaCost, 2, "club cost")
	bull.merge({"x": 0, "y": 0, "hp": 100, "facing": 0, "shield": true}, true)
	engine.damage_fighter(s, bull, 0.55, {"x": 1, "y": 0})
	test.near(bull.hp, 99.72, "blocked decimal rounds to hundredths")
	bull.shield = false
	engine.damage_fighter(s, bull, 1, {"x": -1, "y": 0})
	test.near(bull.hp, 98.52, "back damage retains hundredths")
	engine.damage_fighter(s, bull, 0, {"x": 1, "y": 0})
	test.near(bull.hp, 98.52, "zero stays zero")
	bull.hp = 0.3
	engine.apply_health_damage(s, bull, 0.1)
	engine.apply_health_damage(s, bull, 0.2)
	test.check(bull.hp == 0 and bull.pose == "dead", "decimal lethal damage has no residue")
	return true

func control_deadlines() -> bool:
	for dt in [1.0 / 30, 0.07]:
		var s = _pair()
		var f: Dictionary = s.fighters[0]
		f.pose = "airborne"
		f.poseUntil = 0.35
		while s.time < 3:
			test.check(engine.advance_control(s, f), "control lasts until three seconds")
			s.time += dt
		test.check(not engine.advance_control(s, f) and f.pose == "idle" and s.time <= 3 + dt, "control ends within a tick")
	for elapsed in [2.7, 10.0]:
		var s = _pair()
		var f: Dictionary = s.fighters[0]
		f.pose = "airborne"
		f.poseUntil = 0.35
		s.time = elapsed
		test.equal(engine.advance_control(s, f), elapsed < 3, "catch up across multiple deadlines")
		test.equal(f.pose, "rising" if elapsed < 3 else "idle", "late control pose")
		test.near(f.poseUntil, 3, "recovery deadline is absolute")
	var edge = _ready_pair("club")
	edge.fighters[0].x = 6
	var victim: Dictionary = edge.fighters[1]
	victim.x = 7
	engine.hit(edge, edge.fighters[0])
	edge.time = 0.2
	engine.advance_control(edge, victim)
	test.check(victim.x > 7 and victim.x + victim.radius <= 7.5, "launch clipped at outer edge")
	victim.hp = 0
	engine.advance_control(edge, victim)
	test.check(victim.pose == "dead" and not victim.has("knockback"), "death cancels active flight")
	return true

func weakness_refresh() -> bool:
	var s = _pair()
	var a: Dictionary = s.fighters[0]
	for i in range(2):
		a.buffs = [{"kind": "weakness", "until": 7}]
		engine.sync_stamina(a, s.time)
		test.near(a.maxStamina, a.baseMaxStamina * 0.6, "refresh does not stack cap")
		test.near(a.stamina, a.maxStamina, "weakness clamps current stamina")
		if i == 0:
			engine.toggle_arena(s)
	var paused = s.duplicate(true)
	engine.advance_arena(s, 20)
	test.deep_equal(s, paused, "paused weakness clock")
	engine.sync_stamina(a, 8)
	test.check(a.buffs.is_empty(), "expired weakness removed")
	test.near(a.maxStamina, a.baseMaxStamina, "full cap restored")
	test.near(a.stamina, paused.fighters[0].stamina, "expiry grants no stamina")
	return true

func flight_intervals() -> bool:
	var s = _pair()
	s.fighters.clear()
	var first = _flight(900, "sword", -1, 0, 0, 0)
	first.landsAt = 0.5
	s.items = [first, _flight(901, "shield", 0, -2, 0, 2)]
	s.time = 0.6
	engine.advance_items(s)
	for item in s.items:
		test.check(item.landed and item.landsAt < 0.5, "collision before shorter flight deadline")
	for staggered in [false, true]:
		var coarse = _pair()
		coarse.fighters.clear()
		var second = _flight(901, "shield", 0, -1, 0, 1)
		if staggered:
			second.launched = 0.3
			second.landsAt = 0.7
		coarse.items = [_flight(900, "sword", -1, 0, 1, 0), second]
		var fine = coarse.duplicate(true)
		var grounded = coarse.duplicate(true)
		coarse.time = 0.6 if staggered else 0.8
		engine.advance_items(coarse)
		if staggered:
			fine.time = 0.4
			engine.advance_items(fine)
			test.check(not fine.items[0].landed and not fine.items[1].landed, "staggered shots still flying at 0.4")
			test.near(fine.items[0].x, -0.2, "first staggered progress")
			test.near(fine.items[1].y, -0.5, "second staggered progress")
			fine.time = 0.6
			engine.advance_items(fine)
		else:
			for i in range(1, 25):
				fine.time = i / 30.0
				engine.advance_items(fine)
			grounded.items[1].merge({"landed": true, "x": 0, "y": 0}, true)
			grounded.time = 0.8
			engine.advance_items(grounded)
			test.check(not grounded.items[0].landed, "ground item cannot intercept a flight")
		for i in range(2):
			test.check(fine.items[i].landed and coarse.items[i].landed, "both schedules detect collision")
			for key in ["x", "y", "landsAt"]:
				test.near(fine.items[i][key], coarse.items[i][key], "coarse/fine " + key, 1e-10)
			if staggered:
				test.check(fine.items[i].landsAt > 0.45 and fine.items[i].landsAt < 0.5, "post-grace staggered impact")
	var p = {"x": 0, "y": 0}
	var q = {"x": 2, "y": 0}
	test.equal(engine.swept_circle_time(p, p, q, q, 0.2), null, "stationary separated circles")
	test.equal(engine.swept_circle_time(p, {"x": 1, "y": 0}, {"x": 0.1, "y": 0}, q, 0.2), 0.0, "initial overlap")
	return true

func paid_equipment() -> bool:
	for weapon in ["spear", "hatchet"]:
		var s = _pair()
		var target: Dictionary = s.fighters[0]
		target.facing = -PI / 2 if weapon == "spear" else 0.0
		target.shield = weapon == "hatchet"
		s.fighters[1].x = 6
		s.hand = [{"id": 900, "cardId": weapon}]
		s.stones = [{"id": 901, "color": "blue"}]
		var payment = [901]
		var aim = {"x": 0, "y": 0}
		if weapon == "hatchet":
			s.stones.append_array([{"id": 902, "color": "red"}, {"id": 903, "color": "green"}])
			var before = s.duplicate(true)
			test.check(not engine.play_card(s, 900, aim, [901, 902, 903]), "hatchet requires yellow")
			test.deep_equal(s, before, "wrong-color delivery atomic")
			s.stones.append({"id": 904, "color": "yellow"})
			payment = [901, 902, 904]
		test.check(engine.play_card(s, 900, aim, payment), weapon + " delivery accepted")
		test.equal(target.weapon, "fists", "delivery is not immediate equip")
		var ids: Array = s.stones.map(func(stone): return stone.id)
		for id in payment:
			test.check(not ids.has(id), "selected stone spent")
		if weapon == "hatchet":
			test.check(ids.has(903) and ids.size() == 3, "unselected green and two reward stones remain")
		s.time = s.items[0].landsAt
		engine.advance_items(s)
		test.near(target.maxHp - target.hp, 1.2 if weapon == "spear" else 2, "directional delivery damage")
		test.equal(target.weapon, weapon, "delivery picked up")
		test.equal(target.shield, weapon == "hatchet", "thrown hatchet preserves shield")
		test.check(s.items.is_empty(), "no duplicate ground item")
	return true

func contacts_after_death() -> bool:
	var s = _pair()
	var near_fighter: Dictionary = s.fighters[0]
	var far_fighter: Dictionary = s.fighters[1]
	near_fighter.hp = 1
	far_fighter.facing = PI
	s.items = [_flight(900, "stone", -1, 0, 2, 0), _flight(901, "stone", -2, 0, 2, 0)]
	s.items[0].landsAt = 0.5
	s.time = 1
	engine.advance_items(s)
	test.equal(near_fighter.hp, 0, "leading stone kills near body")
	test.near(far_fighter.maxHp - far_fighter.hp, 1, "trailing stone skips dead contact")
	test.check(s.items.is_empty(), "both stones consumed")
	s = _pair()
	var target: Dictionary = s.fighters[1]
	s.fighters = [target]
	s.items = [_flight(900, "dung", -2, 0, 2, 0), _flight(901, "shield", 0, -2, 0, 2)]
	s.time = 1
	engine.advance_items(s)
	test.check(s.logs.any(func(line): return "半空相撞" in line), "dung intercepted midair")
	test.equal(s.items.map(func(item): return item.weapon), ["shield"], "intercepted dung removed")
	test.check(target.hp == target.maxHp and not target.has("dungDamage") and target.buffs.is_empty(), "intercepted dung causes no damage or weakness")
	return true

func final_deliveries() -> bool:
	var s = _pair()
	var target: Dictionary = s.fighters[0]
	s.fighters = [target]
	target.hp = 1
	s.items = [_flight(900, "pot", -2, 0, 2, 0)]
	engine.toggle_arena(s)
	var paused = s.duplicate(true)
	engine.advance_arena(s, 2)
	test.deep_equal(s, paused, "final throw frozen during pause")
	engine.toggle_arena(s)
	engine.advance_arena(s, 0.1)
	test.equal(s.status, "running", "single survivor waits for pot")
	engine.advance_arena(s, 1)
	test.check(target.hp == 0 and s.status == "finished" and s.resultReason == "draw" and s.get("winnerId") == null, "final pot converts win to draw")
	s = _pair()
	s.time = 299.99
	var shield = _flight(900, "shield", -2, 3, 2, 3)
	shield.launched = 299.99
	shield.landsAt = 300.99
	s.items = [shield]
	engine.advance_arena(s, 0.1)
	test.equal(s.status, "running", "timeout waits for harmless shield")
	engine.advance_arena(s, 1)
	test.check(shield.landed and s.status == "finished", "settlement after harmless landing")
	return true

func feedback_lifetime() -> bool:
	var s = _pair()
	test.check(not s.has("latestThrow"), "fresh arena has no throw feedback")
	s.hand = [{"id": 800, "cardId": "sword"}, {"id": 801, "cardId": "lightning"}]
	s.stones = [{"id": 810, "color": "blue"}, {"id": 811, "color": "blue"}, {"id": 812, "color": "red"}]
	var next: int = s.nextId
	test.check(engine.play_card(s, 800, {"x": 0, "y": 0}, [810, 811]), "launch sword")
	var tracked = {"itemId": next, "handCardId": 800, "itemKind": "sword", "launchedAt": 0.0}
	test.equal(s.latestThrow, tracked, "launch feedback uses hand instance and item IDs")
	test.equal(s.nextId, next + 4, "feedback allocates no extra IDs")
	test.check(engine.play_card(s, 801, {"fighterId": s.fighters[0].id}, [812]), "cast instant spell during flight")
	test.equal(s.latestThrow, tracked, "instant spell preserves tracking")
	s = _pair()
	var old_item = _flight(900, "sword", 0, 0, 0, 0)
	old_item.landed = true
	s.items = [old_item, _flight(901, "sword", -2, 3, 2, 3)]
	tracked = {"itemId": 901, "handCardId": 801, "itemKind": "sword", "launchedAt": 0}
	s.latestThrow = tracked.duplicate(true)
	s.time = 0.1
	engine.advance_items(s)
	test.equal(s.fighters[0].weapon, "sword", "older sword picked up")
	test.equal(s.latestThrow, tracked, "old pickup cannot overwrite latest flight")
	return true

func feedback_outcomes() -> bool:
	for outcome in ["fighter", "ground", "item"]:
		var s = _pair()
		s.items = [_flight(900, "stone", -2, 0, 2, 0)]
		s.latestThrow = {"itemId": 900, "handCardId": 800, "itemKind": "stone", "launchedAt": 0}
		if outcome == "fighter":
			var target: Dictionary = s.fighters[0]
			s.fighters = [target]
			target.shield = true
			target.facing = PI
			target.parryUntil = 2
		else:
			s.fighters.clear()
		if outcome == "item":
			s.items.append(_flight(901, "pot", 0, -2, 0, 2))
		s.time = 1
		engine.advance_items(s)
		test.check(s.items.is_empty() and not s.latestThrow.has("pickup"), "disposable disappears without pickup")
		test.equal(s.latestThrow.impact.reason, outcome, "distinct feedback reason survives removal")
		if outcome == "fighter":
			test.near(s.latestThrow.impact.damage, 0, "parried stone records zero damage")
		elif outcome == "item":
			test.equal(s.latestThrow.impact.otherItemId, 901, "feedback identifies other disposable")
	return true
