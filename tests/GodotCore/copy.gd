extends RefCounted

const Hand = preload("res://src/ui/arena/hand/arena_hand.gd")
const Text = preload("res://src/ui/arena/arena_text.gd")
var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [card_face_numbers, hand_payment_and_redraw, trait_and_delivery_text, traps_and_arrows_log]

func card_face_numbers() -> bool:
	var b: Dictionary = engine.balance
	var expected = {
		"lightning-rain": [b.cardLightningRainAreaRadius * 2, b.cardLightningRainDamage],
		"divine-wrath": [b.cardDivineWrathAreaRadius * 2, b.cardDivineWrathDamage],
		"stone": [b.throwStoneDamage, b.cardStoneThrowRange], "pot": [b.throwPotDamage, b.cardPotThrowRange],
		"dung": [b.cardDungThrowRange, b.throwDungDamage, b.dungDuration, b.dungDamage],
		"spike-pit": [b.trapArm, b.spikeDamage, b.trapLifetime],
		"bear-trap": [b.trapArm, b.bearTrapDamage, b.trapRoot, b.trapLifetime],
		"lightning": [b.lightningDamage], "bloodlust": [b.bloodlustDamage, b.bloodlustDuration], "growth": [b.growthHeal],
	}
	var numbers = RegEx.new()
	if numbers.compile("[0-9]+(?:\\.[0-9]+)?") != OK:
		test.check(false, "card numeral pattern")
		return false
	for id in expected:
		var actual: Array = numbers.search_all(engine.cards[id].description).map(func(found): return found.get_string().to_float())
		test.deep_equal(actual, expected[id], id + " described balance values")
	test.equal(b.dungInterval, 1, "每秒 means a one-second tick")
	for entry in [["club", "兩次有效命中", b.clubDurability, 2], ["bow", "三支箭", b.bowAmmo, 3],
			["deliberate", "最多三張，選一張", b.deliberateCount, 3], ["intuition", "最多兩張", b.intuitionCount, 2]]:
		test.check(engine.cards[entry[0]].description.contains(entry[1]), "Chinese count in " + entry[0])
		test.equal(entry[2], entry[3], "balance agrees with Chinese count")
	return true

func hand_payment_and_redraw() -> bool:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	var panel = Hand.new()
	test.root.add_child(panel)
	panel.bind(engine, state)
	test.equal(panel.cards_row.get_child_count(), engine.balance.initialHand, "initial visible hand count")
	test.equal(panel.stones_row.get_child_count(), engine.balance.initialStones, "initial visible stone count")
	test.check(panel.payment.text.contains("補兩顆魔法石與一張手牌"), "default HUD reward text")
	test.equal(engine.balance.playStones, 2, "reward copy matches gameplay")
	state.hand[0].cardId = "deliberate"
	state.stones[0].color = "blue"
	panel.refresh(true)
	panel.select_card(state.hand[0].id)
	var button = panel.actions.get_node_or_null("SelfPay")
	test.check(button != null and button.text == "支付藍石，抽三選一", "actual payment action text")
	var stones_before: int = state.stones.size()
	test.check(panel.play({}), "play from payment controls")
	var offer: Dictionary = state.get("pendingDeliberation", {})
	test.equal(offer.get("candidates", []).size(), engine.balance.deliberateCount, "offer count matches action text")
	if not offer.is_empty():
		panel.choose(offer, 0)
	test.equal(state.stones.size(), stones_before - 1 + engine.balance.playStones, "actual reward matches text")

	panel.begin_exchange()
	panel.select_card(state.hand[0].id)
	panel.toggle_stone(state.stones[0].id)
	test.check(panel.payment.text.contains("棄 1 石 → 抽 %d 石" % (1 + engine.balance.redrawBonus)), "actual redraw preview")
	var messages: Array = []
	panel.feedback.connect(func(message): messages.append(message))
	panel.confirm_exchange()
	test.check(messages.any(func(message): return message.contains("補 %d 石" % (1 + engine.balance.redrawBonus))), "successful redraw feedback")
	test.check(panel.cooldown != null and panel.cooldown.text.contains("%.1f 秒" % engine.balance.redrawCooldown), "visible cooldown")
	panel.free()
	return true

func trait_and_delivery_text() -> bool:
	var state: Dictionary = engine.create_arena(42)
	var elephant: Dictionary = state.fighters[2]
	engine.apply_dung_status(state, elephant)
	var details: String = Text.details(elephant, state, engine)
	test.check(details.contains("持木棍近戰加 %s 傷害" % engine.balance.elephantClubBonus), "elephant bonus in details")
	test.check(details.contains("每秒 %s 點" % engine.format_hp(engine.balance.dungDamage)), "actual dung details")
	state.latestThrow = {"itemKind": "dung", "impact": {"reason": "fighter", "fighterId": elephant.id,
		"damage": engine.balance.throwDungDamage, "dungApplied": true}}
	var delivery: String = Text.delivery(state, engine)
	test.check(delivery.contains("虛弱 %s 秒、每秒 %s 點持傷" % [engine.format_hp(engine.balance.dungDuration), engine.format_hp(engine.balance.dungDamage)]), "actual dung delivery feedback")
	return true

func traps_and_arrows_log() -> bool:
	var state: Dictionary = engine.create_arena(42)
	var first: Dictionary = state.fighters[0]
	var second: Dictionary = state.fighters[1]
	first.targetId = second.id
	engine.equip(first, "bow")
	for index in range(engine.balance.bowAmmo):
		engine.fire_arrow(state, first)
	test.check(state.logs.any(func(line): return line.contains("用盡三支箭，改以徒手戰鬥")), "arrow exhaustion log")
	test.equal(engine.balance.bowAmmo, 3, "arrow log count")
	state.fighters = [first, second]
	state.arrows.clear()
	second.merge({"x": 0.0, "y": 0.0}, true)
	engine.place_trap(state, second, "bear-trap")
	state.time = state.traps[0].armedAt
	engine.advance_traps(state, 0.0, engine.trap_movement_start(state, 0.0))
	var fragment: String = "受到 %s 點傷害，定身 %s 秒" % [engine.format_hp(engine.balance.bearTrapDamage), engine.format_hp(engine.balance.trapRoot)]
	test.check(state.logs.any(func(line): return line.contains(fragment)), "trap damage and root log")
	return true
