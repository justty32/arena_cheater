extends RefCounted

var _offsets: Dictionary = {}
var _clear_since: Dictionary = {}
var _last_size: Vector2


func reset() -> void:
	_offsets.clear()
	_clear_since.clear()


func _fit(origin: Rect2, offset: Vector2, bounds: Vector2) -> Rect2:
	var limit: Vector2 = (bounds - origin.size - Vector2(4,4)).max(Vector2(4,4))
	return Rect2((origin.position + offset).clamp(Vector2(4,4),limit),origin.size)


func _penalty(rect: Rect2, occupied: Array[Rect2]) -> float:
	var score: float = 0.0
	var padded: Rect2 = rect.grow(3)
	for obstacle: Rect2 in occupied:
		if padded.intersects(obstacle):
			score += padded.intersection(obstacle).get_area()
	return score


func _choose(id: String, origin: Rect2, occupied: Array[Rect2], bounds: Vector2, time: float) -> Rect2:
	var home: Rect2 = _fit(origin,Vector2.ZERO,bounds)
	var home_score: float = _penalty(home,occupied)
	if _offsets.has(id):
		var previous: Rect2 = _fit(origin,_offsets[id],bounds)
		if _penalty(previous,occupied) == 0:
			if home_score == 0:
				if time - float(_clear_since.get_or_add(id,time)) >= 0.3:
					return home
			else:
				_clear_since.erase(id)
			return previous
	_clear_since.erase(id)
	if home_score == 0:
		return home
	var best: Rect2 = home
	var best_score: float = home_score
	var best_distance: float = INF
	for row in range(-3,4):
		for col: float in [0.0,-0.5,0.5,-1.0,1.0]:
			var offset: Vector2 = Vector2(col*(origin.size.x+8),row*(origin.size.y+4))
			var candidate: Rect2 = _fit(origin,offset,bounds)
			var distance: float = candidate.position.distance_squared_to(home.position)
			if best_score == 0 and distance >= best_distance:
				continue
			var score: float = _penalty(candidate,occupied)
			if score < best_score or (score == best_score and distance < best_distance):
				best = candidate
				best_score = score
				best_distance = distance
	return best


func paint(field, support: String, reserved: Array[Rect2] = []) -> void:
	if field.size != _last_size:
		reset()
		_last_size = field.size
	var font: Font = field.get_theme_default_font()
	var occupied: Array[Rect2] = reserved.duplicate()
	var entries: Array[Dictionary] = []
	for actor: Dictionary in field.fighters:
		if actor.hp <= 0:
			_offsets.erase(actor.id)
			_clear_since.erase(actor.id)
			continue
		var body: Rect2 = field.body_rect(actor)
		occupied.append(body)
		var text_size: int = clampi(roundi(11 * field.actor_scale(actor)),11,24)
		var label: String = ("◆ " if actor.id == support else "") + str(actor.name)
		var width: float = maxf(38,font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x+8)
		var extent: Vector2 = Vector2(minf(width,maxf(1,field.size.x-8)),font.get_height(text_size)+12)
		var head: Vector2 = Vector2(body.get_center().x,body.position.y)
		var origin: Rect2 = Rect2(head - Vector2(extent.x/2,extent.y+5),extent)
		entries.append({"actor":actor,"label":label,"font":text_size,"head":head,"origin":origin})
	entries.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if (a.actor.id == support) != (b.actor.id == support):
			return a.actor.id == support
		return str(a.actor.id) < str(b.actor.id))
	for entry: Dictionary in entries:
		var id: String = entry.actor.id
		var rect: Rect2 = _choose(id,entry.origin,occupied,field.size,field.sim_time)
		_offsets[id] = rect.position - entry.origin.position
		entry["rect"] = rect
		occupied.append(rect)
		if rect.position.distance_to(entry.origin.position) > 1:
			var anchor: Vector2 = entry.head
			field.draw_line(anchor,anchor.clamp(rect.position,rect.end),Color("#d8cbb5ac"),1,true)
	for entry: Dictionary in entries:
		var rect: Rect2 = entry.rect
		var actor: Dictionary = entry.actor
		var font_size: int = entry.font
		field.draw_rect(rect,Color("#191921eb"))
		var baseline: Vector2 = rect.position + Vector2(3,1+font.get_ascent(font_size))
		field.draw_string(font,baseline,entry.label,HORIZONTAL_ALIGNMENT_CENTER,maxf(1,rect.size.x-6),
			font_size,Color("#ece0c9"))
		var bar: Rect2 = Rect2(Vector2(rect.position.x+4,rect.end.y-9),Vector2(maxf(1,rect.size.x-8),7))
		field.draw_rect(bar,Color("#35343c"))
		var hp: float = clampf(float(actor.hp)/maxf(1,actor.maxHp),0,1)
		var stamina: float = clampf(float(actor.stamina)/maxf(1,actor.maxStamina),0,1)
		field.draw_rect(Rect2(bar.position,Vector2(bar.size.x*hp,3)),
			Color("#85c5a2") if actor.id == support else Color("#cfaa75"))
		field.draw_rect(Rect2(bar.position+Vector2(0,4),Vector2(bar.size.x*stamina,2)),Color("#70a7b7"))
