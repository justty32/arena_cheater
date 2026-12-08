extends RefCounted

const Paint = preload("field_paint.gd")
const Gear = preload("field_equipment.gd")
const GOLD = Color("#f6d99a")
const INVALID = Color("#efa99f")


static func _ring(field, at: Vector2, radius: float, fill: Color, edge: Color) -> void:
	Paint.ellipse(field,at,Paint.FLOOR_ASPECT * radius * field.field_scale,fill,edge,1.6)


## The sampling and intersection are in screen space, after the floor projection.
static func _clipped_ring(field, at: Vector2, radius: float, limit: float, tint: Color) -> void:
	var outline: PackedVector2Array = Paint.ellipse_points(at,Paint.FLOOR_ASPECT*field.field_scale*radius)
	var floor_edge: PackedVector2Array = Paint.ellipse_points(field.center,Paint.FLOOR_ASPECT*field.field_scale*limit)
	floor_edge.resize(floor_edge.size()-1)
	var disc: PackedVector2Array = outline.duplicate()
	disc.resize(disc.size()-1)
	var pieces: Array[PackedVector2Array] = Geometry2D.intersect_polygons(disc,floor_edge)
	for polygon: PackedVector2Array in pieces:
		if polygon.size() >= 3:
			field.draw_colored_polygon(polygon,Color(tint,tint.a*0.15))
	for arc: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(outline,floor_edge):
		if arc.size() >= 2:
			field.draw_polyline(arc,tint,1.7,true)


static func _marker(field, at: Vector2, legal: bool, tint: Color) -> void:
	var axis: Vector2 = Vector2(5,0) if legal else Vector2(5,5)
	field.draw_line(at-axis,at+axis,tint,2,true)
	axis = axis.orthogonal()
	field.draw_line(at-axis,at+axis,tint,2,true)


static func preview(field, engine, card: Dictionary, hover: bool, local: Vector2, supported_id: String) -> Array:
	var targets: Array = []
	var mode: String = card.get("target","")
	var aim: Vector2 = field.world_point(local)
	var point: Dictionary = {"x":aim.x,"y":aim.y}
	if card.is_empty() or engine == null:
		return targets
	if mode == "ground":
		var origin: Vector2 = field.point_of(engine.throw_origin)
		var seat: Vector2 = field.project(origin)
		var reach: float = card.get("throwRange",INF)
		_ring(field,field.center,field.throw_radius,Color.TRANSPARENT,Color("#d5b97d88"))
		if is_finite(reach):
			_clipped_ring(field,seat,reach,field.throw_radius,GOLD)
		Paint.ellipse(field,seat,Vector2(6,4),GOLD,Color.WHITE)
		var message: String = "投擲席 · %sm" % reach if is_finite(reach) else "投擲席"
		Paint.caption(field,seat+Vector2(0,16),message,GOLD,11)
		field.preview_message = "輕點投擲，按住預覽，滑動取消。"
		if hover:
			var inside: bool = aim.length() <= field.throw_radius
			var legal: bool = engine.is_throwable_target(card,point)
			var tint: Color = GOLD if legal else INVALID
			field.draw_dashed_line(seat,local,tint,1.5,5,true)
			_marker(field,local,legal,tint)
			if legal:
				var contact: Variant = engine.preview_throw_contact(card,point,field.fighters)
				field.preview_message = "目前路徑上沒有鬥士。"
				if contact is Dictionary and not contact.is_empty():
					targets.append(contact.id)
					field.preview_message = "可能先撞到 %s%s" % [contact.name,
						"（你支持的鬥士）" if contact.id == supported_id else ""]
					var foot: Vector2 = field.project(field.point_of(contact))
					Paint.ellipse(field,foot,Vector2(25,11)*field.actor_scale(contact),Color.TRANSPARENT,GOLD,2)
			else:
				var reason: String = "超出 %sm" % reach if inside else "場界不可投"
				field.preview_message = reason + "，無法投擲。"
	elif mode == "trap":
		field.preview_message = "輕點布置陷阱，按住預覽，滑動取消。"
		if hover:
			var legal: bool = engine.is_trap_target(card,point)
			if legal:
				_ring(field,local,field.trap_radius,Color("#edd69835"),GOLD)
				field.preview_message = "可布置%s" % card.name
			else:
				field.preview_message = "位置越界，無法布置陷阱。"
			_marker(field,local,legal,GOLD if legal else INVALID)
	elif mode == "area":
		var reach: float = card.areaRadius
		var description: String = "範圍直徑 %sm" % (reach*2)
		field.preview_message = description + " · 輕點施放，按住預覽，滑動取消。"
		if hover:
			var legal: bool = engine.is_area_spell_target(card,point)
			var affected: Array = engine.area_spell_targets(field.fighters,card,point)
			for fighter: Dictionary in affected:
				targets.append(fighter.id)
			var tint: Color = Paint.color(card.color,GOLD) if not targets.is_empty() else Color("#d2b9a2")
			_clipped_ring(field,local,reach,field.radius,tint)
			_marker(field,local,legal,tint if legal else INVALID)
			if not legal:
				field.preview_message = description + " · 圓心越界，無法施放。"
			elif targets.is_empty():
				field.preview_message = description + " · 命中 0 位，空圈，沒有存活鬥士。"
			else:
				field.preview_message = description + " · 命中 %s 位鬥士" % targets.size()
				if targets.has(supported_id):
					field.preview_message += "，包括你支持的鬥士！"
	return targets


static func traps(field, entries: Array) -> void:
	for trap: Dictionary in entries:
		if field.sim_time >= trap.expiresAt:
			continue
		var at: Vector2 = field.project(field.point_of(trap))
		var radius: float = field.field_scale*field.trap_radius
		var armed: bool = field.sim_time >= trap.armedAt
		if trap.kind == "bear-trap":
			var steel: Color = Color("#a4e3d5") if armed else Color("#63847f")
			Paint.ellipse(field,at,Vector2(1,0.57)*radius,Color("#253d39"),steel,1.5)
			for side: float in [-1.0,1.0]:
				var teeth: PackedVector2Array = []
				for tooth in range(5):
					var x: float = -0.68 + tooth*0.3
					teeth.append(at+Vector2(x,side*0.42)*radius)
					teeth.append(at+Vector2(x+0.14,side*(0.08 if armed else 0.28))*radius)
				field.draw_polyline(teeth,steel,1.6,true)
			field.draw_rect(Rect2(at-Vector2(0.15,0.1)*radius,Vector2(0.3,0.2)*radius),GOLD)
		else:
			_ring(field,at,field.trap_radius,Color("#322a29"),Color("#dac29a"))
			for x: float in [-0.5,0.5,0.0]:
				var foot: Vector2 = at + Vector2(x,0.35 if x == 0 else 0.12)*radius
				if armed:
					field.draw_colored_polygon(PackedVector2Array([foot+Vector2.LEFT*radius*0.18,
						foot+Vector2(0.05,-1.2 if x == 0 else -0.9)*radius,
						foot+Vector2.RIGHT*radius*0.18]),Color("#eee0bb"))
				else:
					field.draw_line(foot,foot+Vector2(0.18,-0.42)*radius,Color("#b59a77"),2,true)


static func item(field, data: Dictionary) -> void:
	var at: Vector2 = field.project(field.point_of(data))
	var progress: float = clampf((field.sim_time-data.launched)/maxf(0.001,data.landsAt-data.launched),0,1)
	var landed: bool = data.landed
	var lift: float = 0.0 if landed else sin(progress*PI)*field.field_scale*2.3
	var size_px: float = field.field_scale/42.0
	Paint.ellipse(field,at,Vector2(11,4)*size_px,Color("#15121a55"))
	if landed:
		Paint.ellipse(field,at,Vector2(15,6)*size_px,Color("#e9c97d36"),Color("#e9c97d77"))
	field.draw_set_transform(at-Vector2(0,lift),PI/3 if landed else progress*PI*3,Vector2.ONE*size_px)
	Gear.draw(field,data.weapon)
	field.draw_set_transform_matrix(Transform2D.IDENTITY)


static func arrow(field, data: Dictionary) -> void:
	var at: Vector2 = field.project(field.point_of(data))-Vector2(0,field.field_scale*0.75)
	var angle: float = atan2(data.vy*Paint.FORESHORTENING,data.vx)
	field.draw_set_transform(at,angle,Vector2.ONE*field.field_scale/38.0)
	field.draw_line(Vector2(-16,0),Vector2(8,0),GOLD,1.6,true)
	Gear.shape(field,[11,0,5,-3,5,3],Gear.STEEL)
	for side: float in [-1.0,1.0]:
		field.draw_line(Vector2(-13,0),Vector2(-19,side*3),Color("#c9beaa"),1.6,true)
	field.draw_set_transform_matrix(Transform2D.IDENTITY)


static func area_effect(field, effect: Dictionary) -> void:
	var age: float = field.sim_time-effect.at
	if effect.kind != "area" or age < 0 or age >= 1.2:
		return
	var radius: float = effect.get("areaRadius",0.0)
	if radius <= 0:
		return
	var tint: Color = Paint.color(effect.color,GOLD)
	tint.a = 1.0-age/1.2
	var at: Vector2 = field.project(field.point_of(effect))
	_clipped_ring(field,at,radius,field.radius,tint)
	_clipped_ring(field,at,radius*lerpf(0.45,1.0,minf(age/0.8,1)),field.radius,Color(tint,tint.a*0.65))
	var strong: bool = effect.get("cardId") == "divine-wrath"
	for i in range(5 if strong else 3):
		var site: Vector2 = field.point_of(effect)
		if i > 0:
			site += Vector2.from_angle(i*2.4)*radius*0.55
		if site.length() > field.radius or age >= 0.65:
			continue
		var end: Vector2 = field.project(site)
		var unit: float = field.field_scale*(0.8 if strong else 0.6)
		var bolt: PackedVector2Array = []
		for v: Vector2 in [Vector2(0.2,-2),Vector2(-0.3,-1),Vector2(0.2,-1.12),Vector2(-0.2,0)]:
			bolt.append(end+v*unit)
		field.draw_polyline(bolt,Color(tint,1-age/0.65),2.5 if strong else 1.5,true)


static func floating_effect(field, effect: Dictionary) -> void:
	var age: float = field.sim_time-effect.at
	if age < 0 or age >= 1.2:
		return
	var at: Vector2 = field.project(field.point_of(effect))
	var tint: Color = Paint.color(effect.color,GOLD)
	tint.a = 1.0-age/1.2
	if effect.kind == "spell":
		Paint.ellipse(field,at,Vector2(10+35*age,4+15*age),Color.TRANSPARENT,tint,2)
	var kind: String = effect.get("itemKind","")
	if effect.kind == "impact" and kind in ["stone","pot","dung"]:
		var unit: float = field.field_scale/32.0
		var debris: Color = Color("#a18798") if kind == "dung" else Gear.STEEL
		if kind == "pot":
			debris = Color("#df9f6b")
		debris.a = tint.a
		Paint.ellipse(field,at,Vector2(6+age*19,3+age*8)*unit,Color.TRANSPARENT,debris)
		for i in range(7):
			var offset: Vector2 = Vector2.from_angle(i*2.4)*(5+age*(18+i*2))
			offset.y = offset.y*0.45-sin(minf(1,age/0.7)*PI)*(6+i)
			var pos: Vector2 = at+offset*unit
			if kind == "pot":
				field.draw_colored_polygon(PackedVector2Array([pos+Vector2(-3,-3)*unit,
					pos+Vector2(4,-1)*unit,pos+Vector2(1,4)*unit]),debris)
			else:
				var radii: Vector2 = Vector2(4,2) if kind == "dung" else Vector2.ONE*(1+i%2)
				Paint.ellipse(field,pos,radii*unit,debris,Color.TRANSPARENT,1,12)
	Paint.caption(field,at-Vector2(0,field.field_scale*1.8+age*25),effect.text,tint,
		maxi(11,roundi(field.field_scale*0.36)))
