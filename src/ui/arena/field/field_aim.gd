extends RefCounted

const Text = preload("res://src/ui/arena/arena_text.gd")
const DAMAGE = Color("#ef8074")
const BENEFIT = Color("#8cd6a3")
const OTHER = Color("#83bafa")

## Hit boxes win over nearby candidates. Within an overlap use depth, then distance and ID.
static func pick(field, local: Vector2, reach: float, ground: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var best_hit = false
	var best_distance = INF
	for f: Dictionary in field.fighters:
		var body: Rect2 = field.body_rect(f)
		var hit = not ground and body.has_point(local)
		var anchor: Vector2 = field.project(field.point_of(f)) if ground else body.get_center()
		var distance = local.distance_to(anchor)
		if not hit and distance > reach:
			continue
		var better = best.is_empty()
		if not better:
			if hit != best_hit:
				better = hit
			elif hit and f.y != best.y:
				better = f.y > best.y
			elif distance != best_distance:
				better = distance < best_distance
			else:
				better = str(f.id) < str(best.id)
		if better:
			best = f
			best_hit = hit
			best_distance = distance
	return best

static func target(field, local: Vector2, card: Dictionary) -> Dictionary:
	var snap = field.setting("snap_enabled",true)
	var reach = float(field.setting("snap_distance",16.0)) if snap else 0.0
	match card.target:
		"self":
			return {}
		"fighter":
			var f = pick(field,local,reach)
			return {"fighterId":f.id} if not f.is_empty() else {}
	var point: Vector2 = field.world_point(local)
	if snap:
		var f = pick(field,local,reach,true)
		if not f.is_empty():
			return {"x":f.x,"y":f.y}
	return {"x":point.x,"y":point.y}

static func inspect(engine,state: Dictionary,card: Dictionary,hand_id: int,stones: Array,aim: Dictionary) -> Dictionary:
	var validation: Dictionary = engine.validate_card_play(state,hand_id,aim,stones)
	var classification = "控制／其他"
	var tint = OTHER
	var affected: Array = []
	var extra = ""
	match card.id:
		"growth","bloodlust":
			classification = "治療／增益"
			tint = BENEFIT
		"lightning","lightning-rain","divine-wrath","spike-pit","stone","pot","dung":
			classification = "傷害"
			tint = DAMAGE
			if card.id == "dung":
				extra = " · 虛弱／持續傷害"
		"bear-trap":
			extra = " · 定身／傷害"
	if card.target == "fighter" and aim.has("fighterId"):
		affected.append(aim.fighterId)
		extra += " · "+Text.fighter_name(state,aim.fighterId)
	elif card.target == "area":
		for f in engine.area_spell_targets(state.fighters,card,aim):
			affected.append(f.id)
		extra += " · 直徑 %sm · 命中 %d 位"%[card.areaRadius*2,affected.size()]
	elif card.target == "ground":
		var first = engine.preview_throw_contact(card,aim,state.fighters)
		if first != null:
			affected.append(first.id)
			extra += " · 可能先撞到 "+str(first.name)
		if engine.throw_profiles[card.id].damage > 0 and card.id not in ["pot","stone","dung"]:
			extra += " · 投擲傷害"
	elif card.target == "self":
		extra += " · "+str(card.description)
	if state.supportedId in affected:
		extra += "（你支持的鬥士）"
	var message = "%s · %s%s"%[card.name,classification,extra]
	if not validation.ok:
		message += "\n× "+Text.reason(validation.reason)
	return {"hand_id":hand_id,"target":aim.duplicate(),"ok":validation.ok,"reason":validation.get("reason",""),
		"affected":affected,"color":tint,"classification":classification,"message":message}
