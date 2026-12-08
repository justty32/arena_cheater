extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")
const Damage = preload("res://src/sim/arena/rules/damage.gd")
const Status = preload("res://src/sim/arena/rules/status.gd")
const Equipment = preload("res://src/sim/arena/rules/equipment.gd")

static func launch_item(ctx: Config, state: Dictionary, hand_card_id: Variant, card: Dictionary, aim: Dictionary) -> void:
	var item_id: int = state.nextId
	state.nextId += 1
	state.items.append({
		"id": item_id, "weapon": card.id, "x": ctx.throw_origin.x, "y": ctx.throw_origin.y,
		"fromX": ctx.throw_origin.x, "fromY": ctx.throw_origin.y, "toX": aim.x, "toY": aim.y,
		"launched": state.time,
		"landsAt": state.time + Geometry.distance(ctx.throw_origin, aim) / ctx.balance.throwSpeed + ctx.balance.throwDelay,
		"landed": false,
	})
	state.latestThrow = {
		"itemId": item_id, "handCardId": hand_card_id, "itemKind": card.id, "launchedAt": state.time,
	}
	if ctx.throw_profiles[card.id].disposable:
		Feedback.arena_log(state, "投擲%s" % card.name)
	else:
		Feedback.arena_log(state, "投送%s，任何鬥士都能搶走它" % card.name)

static func _throw_hit_time(ctx: Config, start: Dictionary, finish: Dictionary, fighter: Dictionary):
	return Geometry.swept_circle_time(start, finish, fighter, fighter, fighter.radius + ctx.balance.throwPadding)

static func preview_throw_contact(ctx: Config, card: Dictionary, aim, fighters: Array):
	if aim == null or not Geometry.is_throwable_target(ctx, card, aim):
		return null
	var first = null
	var first_time = INF
	for fighter in fighters:
		if fighter.hp <= 0:
			continue
		var t = _throw_hit_time(ctx, ctx.throw_origin, aim, fighter)
		if t != null and (first == null or t < first_time or (t == first_time and fighter.id < first.id)):
			first = fighter
			first_time = t
	return first

static func position_at(item: Dictionary, time: float) -> Dictionary:
	var duration: float = item.landsAt - item.launched
	var p = 1.0 if duration <= 0 else clampf((time - item.launched) / duration, 0, 1)
	return {"x": item.fromX + (item.toX - item.fromX) * p, "y": item.fromY + (item.toY - item.fromY) * p}

static func _previous_time(item: Dictionary) -> float:
	var dx: float = item.toX - item.fromX
	var dy: float = item.toY - item.fromY
	var length_squared = dx * dx + dy * dy
	var p = ((item.x - item.fromX) * dx + (item.y - item.fromY) * dy) / length_squared if length_squared > 0 else 0.0
	return item.launched + clampf(p, 0, 1) * (item.landsAt - item.launched)

static func _throw_record(state: Dictionary, item: Dictionary) -> Dictionary:
	var owner = state
	if item.has("casterId"):
		for actor in state.get("opponents", []):
			if actor.id == item.casterId:
				owner = actor
				break
	var record: Dictionary = owner.get("latestThrow", {})
	return record if record.get("itemId") == item.id else {}

static func _land_item(ctx: Config, state: Dictionary, item: Dictionary, time: float, context: Dictionary) -> void:
	item.merge(position_at(item, time), true)
	item.landed = true
	item.toX = item.x
	item.toY = item.y
	item.landsAt = time
	var record = _throw_record(state, item)
	if not record.is_empty():
		context.merge({"at": time, "x": item.x, "y": item.y})
		record.impact = context
	var label = "陶罐碎裂" if item.weapon == "pot" else ctx.cards[item.weapon].name + "落地"
	if ctx.throw_profiles[item.weapon].disposable:
		Feedback.arena_log(state, label)
	state.effects.append({"id": state.nextId, "x": item.x, "y": item.y, "at": time, "kind": "impact",
		"itemKind": item.weapon, "text": label, "color": "#c58f67" if item.weapon == "pot" else "#c6b493"})
	state.nextId += 1

static func _contact_before(a: Dictionary, b: Dictionary) -> bool:
	if a.time != b.time:
		return a.time < b.time
	if a.has("b") != b.has("b"):
		return a.has("b")
	if a.a.id != b.a.id:
		return a.a.id < b.a.id
	if a.has("b"):
		return a.b.id < b.b.id
	return a.fighter.id < b.fighter.id

static func _flight_contacts(ctx: Config, state: Dictionary, flying: Array) -> Array:
	var contacts: Array = []
	for i in range(flying.size()):
		var a: Dictionary = flying[i]
		var previous = _previous_time(a)
		for j in range(i + 1, flying.size()):
			var b: Dictionary = flying[j]
			var start = maxf(maxf(previous, _previous_time(b)), maxf(a.launched + ctx.balance.throwGrace, b.launched + ctx.balance.throwGrace))
			var finish = minf(state.time, minf(a.landsAt, b.landsAt))
			if finish < start:
				continue
			var t = Geometry.swept_circle_time(position_at(a, start), position_at(a, finish), position_at(b, start), position_at(b, finish), ctx.balance.throwMutualPadding)
			if t != null:
				contacts.append({"a": a, "b": b, "time": start + (finish - start) * t})
		var start = maxf(previous, a.launched)
		var finish = minf(state.time, a.landsAt)
		if finish < start:
			continue
		for fighter in state.fighters:
			if fighter.hp > 0:
				var t = _throw_hit_time(ctx, position_at(a, start), position_at(a, finish), fighter)
				if t != null:
					contacts.append({"a": a, "fighter": fighter, "time": start + (finish - start) * t})
	contacts.sort_custom(func(a, b): return _contact_before(a, b))
	return contacts

static func _hit_with_item(ctx: Config, state: Dictionary, item: Dictionary, fighter: Dictionary, time: float) -> void:
	var profile: Dictionary = ctx.throw_profiles[item.weapon]
	var hp_before: float = fighter.hp
	if profile.damage > 0:
		if profile.bypassDefense:
			Damage.apply_health_damage(ctx, state, fighter, profile.damage)
			Feedback.effect(state, fighter, "−" + Feedback.format_hp(profile.damage), "#f0a393")
		else:
			Damage.damage_fighter(ctx, state, fighter, profile.damage, {"x": item.fromX, "y": item.fromY})
	var impact = {"reason": "fighter", "fighterId": fighter.id, "damage": roundf((hp_before - fighter.hp) * 100) / 100.0}
	var message: String = ctx.cards[item.weapon].name + "命中" + fighter.name
	if item.weapon == "dung" and fighter.hp > 0:
		Status.apply_dung_status(ctx, state, fighter)
		impact.dungApplied = true
		message += "，造成虛弱與持傷"
	Feedback.arena_log(state, message)
	_land_item(ctx, state, item, time, impact)

static func advance_items(ctx: Config, state: Dictionary, _dt: float = 0.0) -> void:
	var flying: Array = state.items.filter(func(item): return not item.landed)
	for contact in _flight_contacts(ctx, state, flying):
		if contact.a.landed:
			continue
		if contact.has("b"):
			if not contact.b.landed:
				_land_item(ctx, state, contact.a, contact.time, {"reason": "item", "otherItemId": contact.b.id})
				_land_item(ctx, state, contact.b, contact.time, {"reason": "item", "otherItemId": contact.a.id})
				Feedback.arena_log(state, "投送物在半空相撞，掉落競技場")
		elif contact.fighter.hp > 0:
			_hit_with_item(ctx, state, contact.a, contact.fighter, contact.time)
	for item in flying:
		if not item.landed:
			if state.time >= item.landsAt:
				_land_item(ctx, state, item, item.landsAt, {"reason": "ground"})
			else:
				item.merge(position_at(item, state.time), true)
	var remaining: Array = []
	for item in state.items:
		if not item.landed or (not ctx.throw_profiles[item.weapon].disposable and not _try_pickup(ctx, state, item)):
			remaining.append(item)
	state.items = remaining

static func _try_pickup(ctx: Config, state: Dictionary, item: Dictionary) -> bool:
	var nearest = null
	var best_distance = INF
	for fighter in state.fighters:
		if fighter.hp <= 0 or fighter.pose in ["fallen", "airborne", "rising"] or not Equipment.can_equip(fighter, item.weapon):
			continue
		var d = Geometry.distance(fighter, item)
		if d <= fighter.radius + ctx.balance.pickupGap and (d < best_distance or (d == best_distance and fighter.id < nearest.id)):
			nearest = fighter
			best_distance = d
	if nearest == null:
		return false
	Equipment.equip(ctx, nearest, item.weapon)
	var record = _throw_record(state, item)
	if not record.is_empty():
		record.pickup = {"at": state.time, "fighterId": nearest.id}
	var label: String = ctx.cards[item.weapon].name
	Feedback.effect(state, nearest, "拾取" + label, "#ebc982", "pickup")
	Feedback.arena_log(state, nearest.name + " 拾取" + label)
	return true
