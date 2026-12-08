extends RefCounted

const Paint = preload("field_paint.gd")
const ANGLES = [90, -115, -65, 150, 30, -155, -25]
const INK = Color("#221e2a")
const GOLD = Color("#e9c184")
var player_light = 0.0
var pulse: Tween
var npc_pulses: Dictionary = {}
var npc_lights: Dictionary = {}
var seen_casts: Dictionary = {}

func reset() -> void:
	if pulse != null:
		pulse.kill()
	player_light = 0.0
	for tween in npc_pulses.values():
		tween.kill()
	npc_pulses.clear()
	npc_lights.clear()
	seen_casts.clear()

func notice(field: Control) -> void:
	if pulse != null:
		pulse.kill()
	player_light = 1.0
	field.queue_redraw()
	pulse = field.create_tween()
	pulse.tween_method(_fade.bind(field), 1.0, 0.0, 0.75)

func _fade(value: float, field: Control) -> void:
	player_light = value
	field.queue_redraw()

func observe(field: Control, state: Dictionary) -> void:
	for actor in state.get("opponents", []):
		var action: Dictionary = actor.lastAction
		if action.get("kind") != "cast" or seen_casts.get(actor.id) == action.time:
			continue
		seen_casts[actor.id] = action.time
		if state.time - action.time > 0.75:
			continue
		if npc_pulses.has(actor.id):
			npc_pulses[actor.id].kill()
		var tween = field.create_tween()
		npc_pulses[actor.id] = tween
		_fade_npc(1.0, field, actor.id)
		tween.tween_method(_fade_npc.bind(field, actor.id), 1.0, 0.0, 0.75)

func _fade_npc(value: float, field: Control, id: String) -> void:
	npc_lights[id] = value
	field.queue_redraw()

static func seat(radius: float, index: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(ANGLES[index])) * radius * 1.32

static func figure_scale(field) -> float:
	return maxf(field.field_scale / 32.0, 0.6 * field.zoom)

static func _patch(canvas: CanvasItem, points: PackedVector2Array, tint: Color) -> void:
	canvas.draw_colored_polygon(points, tint)
	var edges = points.duplicate()
	edges.append(points[0])
	canvas.draw_polyline(edges, INK, 1.15, true)

func labels(field, state: Dictionary) -> Array:
	var placed: Array = []
	var opponents: Array = state.get("opponents", [])
	for i in range(1 + mini(6, opponents.size())):
		var actor: Dictionary = state if i == 0 else opponents[i - 1]
		var supporter: Dictionary = {}
		for fighter in field.fighters:
			if fighter.id == actor.get("supportedId"):
				supporter = fighter
				break
		if supporter.is_empty():
			continue
		var at: Vector2 = field.project(seat(field.radius, i))
		var font_size = clampi(roundi(11 * sqrt(field.zoom)), 10, 15)
		var font: Font = field.get_theme_default_font()
		var title = "你" if i == 0 else str(actor.name)
		var label = title + "·" + str(supporter.name).get_slice("・", 0)
		var width = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var scale_px = figure_scale(field)
		var behind = seat(field.radius, i).y < 0
		var baseline = at.y - 43 * scale_px if behind else at.y + font_size + 3 * scale_px
		var bounds = Rect2(at.x - width / 2, baseline - font.get_ascent(font_size), width,
			font.get_ascent(font_size) + font.get_descent(font_size)).grow(3)
		var original = bounds.position
		var viewport = Rect2(Vector2.ZERO, field.size)
		var position_hint = _label_position(bounds, viewport, placed) if viewport.has_point(at) else null
		var visible = position_hint != null
		if visible:
			bounds.position = position_hint
		var silhouette = Rect2(at + Vector2(-13,-41) * scale_px, Vector2(30,46) * scale_px)
		placed.append({"index": i, "supporter": supporter, "actor": actor, "at": at, "bounds": bounds, "body": silhouette,
			"baseline": Vector2(at.x, baseline) + bounds.position - original,
			"text": label, "fontSize": font_size, "visible": visible})
	return placed

static func _label_position(bounds: Rect2, viewport: Rect2, placed: Array) -> Variant:
	# The closest free rectangle starts at the preferred coordinate, a frame
	# edge, or the edge of a previously placed label on each axis.
	var limit = viewport.size - bounds.size - Vector2.ONE
	if limit.x < 1 or limit.y < 1:
		return null
	var preferred = bounds.position.clamp(Vector2.ONE, limit)
	var xs = [preferred.x, 1.0, limit.x]
	var ys = [preferred.y, 1.0, limit.y]
	var occupied: Array[Rect2] = []
	for label in placed:
		if label.visible:
			var obstacle: Rect2 = label.bounds
			occupied.append(obstacle)
			xs.append_array([obstacle.end.x + 1, obstacle.position.x - bounds.size.x - 1])
			ys.append_array([obstacle.end.y + 1, obstacle.position.y - bounds.size.y - 1])
	var best = null
	var nearest = INF
	for x in xs:
		for y in ys:
			var point = Vector2(x, y)
			var cost = point.distance_squared_to(preferred)
			if cost >= nearest or point != point.clamp(Vector2.ONE, limit):
				continue
			var trial = Rect2(point, bounds.size)
			if occupied.any(func(rect): return rect.intersects(trial)):
				continue
			if cost == 0:
				return point
			nearest = cost
			best = point
	return best

func reserved_rects(seats: Array) -> Array[Rect2]:
	var occupied: Array[Rect2] = []
	for p in seats:
		occupied.append(p.body)
		if p.visible:
			occupied.append(p.bounds)
	return occupied

func paint(field, seats: Array) -> void:
	for p in seats:
		var i: int = p.index
		var supporter: Dictionary = p.supporter
		var actor: Dictionary = p.actor
		var active: bool = i == 0 or supporter.hp > 0
		var accent = Paint.color(supporter.color, GOLD) if active else Color("#827e81")
		var light: float = player_light if i == 0 else npc_lights.get(actor.id, 0.0)
		var at: Vector2 = p.at
		var scale_px = figure_scale(field)
		field.draw_set_transform(at, 0.0, Vector2.ONE * scale_px)
		_figure(field, accent, active, light if active else 0.0)
		field.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if p.visible:
			Paint.caption(field, p.baseline, p.text, accent.lightened(0.18), p.fontSize)

func _figure(field: CanvasItem, accent: Color, active: bool, light: float) -> void:
	var cloth = Color("#514364") if active else Color("#47454d")
	var skin = Color("#d2ad8d") if active else Color("#928d89")
	Paint.ellipse(field, Vector2.ZERO, Vector2(12, 4), Color("#171320aa"))
	_patch(field, PackedVector2Array([Vector2(-4,-24),Vector2(4,-24),Vector2(10,0),Vector2(2,-1),Vector2(-9,0)]), cloth)
	_patch(field, PackedVector2Array([Vector2(-4,-22),Vector2(2,-19),Vector2(3,-5),Vector2(-1,-7)]), accent)
	field.draw_circle(Vector2(0,-25), 5.0, skin)
	_patch(field, PackedVector2Array([Vector2(-9,-27),Vector2(-5,-30),Vector2(-2,-40),Vector2(3,-38),Vector2(2,-35),Vector2(6,-30),Vector2(9,-28)]), cloth.lightened(0.16))
	field.draw_line(Vector2(-5,-30),Vector2(5,-30),accent,2.2,true)
	field.draw_line(Vector2(9,-1),Vector2(12,-28),Color("#b99b7c"),2.2,true)
	field.draw_line(Vector2(4,-20),Vector2(10,-16),cloth.lightened(0.18),4.0,true)
	field.draw_circle(Vector2(10,-16),1.8,skin)
	var tip = Vector2(12,-29)
	if light > 0.0:
		field.draw_circle(tip, 4 + 5 * light, Color(accent, 0.28 * light))
		for ray in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			field.draw_line(tip + ray * 3, tip + ray * (3 + 7 * light), Color(GOLD, light),1.2,true)
	field.draw_circle(tip, 2.5, accent.lerp(Color.WHITE, light))
