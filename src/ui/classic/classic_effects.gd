extends RefCounted

const Display = preload("classic_display.gd")
const COLORS = {
	"arrow": Color("#ffe3a8"), "slash": Color("#fff0bd"),
	"fireball": Color("#ff9b45"), "bolt": Color("#b2b8ff"), "heal": Color("#a0efbb"),
}
const LIFETIME = 1.05

var _last_id: int = 0
var _impacts: Array[Dictionary] = []


func reset() -> void:
	_last_id = 0
	_impacts.clear()


func capture(state: Dictionary) -> void:
	var events: Array = state.events
	var start: int = events.size()
	while start > 0 and events[start - 1].id > _last_id:
		start -= 1
	for index in range(start, events.size()):
		var event: Dictionary = events[index]
		_last_id = event.id
		if event.kind not in ["attack", "cast", "power", "cheat"] or state.elapsed - event.time >= LIFETIME:
			continue
		var target: Dictionary = Display.find_unit(state, event.targetId)
		if target.is_empty():
			continue
		var source: Dictionary = Display.find_unit(state, event.get("sourceId"))
		var center: Vector2 = Display.center(target)
		var angle: float = 0.0 if source.is_empty() else Display.center(source).angle_to_point(center)
		_impacts.append({"point": center, "angle": angle, "kind": _impact_kind(event, source),
			"time": event.time, "amount": event.amount, "lane": int(event.id) % 3 - 1})
	while not _impacts.is_empty() and state.elapsed - _impacts.front().time >= LIFETIME:
		_impacts.pop_front()


func _impact_kind(event: Dictionary, source: Dictionary) -> String:
	if event.kind == "cheat":
		return "heal"
	if source.get("role") == "guard":
		return "slash"
	if event.kind == "cast":
		return "fireball"
	return "bolt" if source.get("role") == "mage" else "arrow"


func paint(canvas: Control, state: Dictionary, origin: Vector2, cell: float, reduced: bool, font: Font) -> void:
	for shot: Dictionary in state.projectiles:
		_projectile(canvas, state, shot, origin, cell, reduced)
	for hit: Dictionary in _impacts:
		var age: float = state.elapsed - hit.time
		var point: Vector2 = origin + Vector2(hit.point) * cell
		var color: Color = COLORS[hit.kind]
		if age < 0.45:
			var burst: float = age / 0.45
			var radius: float = cell * (0.3 if reduced else 0.17 + burst * 0.35)
			_burst(canvas, point, radius, hit, Color(color, 1.0 - burst))
		var progress: float = clampf(age / LIFETIME, 0.0, 1.0)
		var label: String = ("%s%d" % ["+" if hit.kind == "heal" else "−", roundi(hit.amount)])
		var pixels: int = clampi(int(cell * 0.3), 13, 26)
		var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		point += Vector2(hit.lane * cell * 0.15 - width / 2, -cell * (0.35 if reduced else 0.2 + progress * 0.48))
		var alpha: float = minf(1.0, (1.0 - progress) / 0.35)
		# Keep edge hits legible inside the board control's clip rectangle.
		point.x = clampf(point.x, 2, canvas.size.x - width - 2)
		point.y = maxf(point.y, pixels + 2)
		canvas.draw_string_outline(font, point, label, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 4, Color(Color.BLACK, alpha))
		canvas.draw_string(font, point, label, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, Color(color, alpha))


func _projectile(canvas: Control, state: Dictionary, shot: Dictionary, origin: Vector2, cell: float, reduced: bool) -> void:
	var start: Vector2 = origin + (Vector2(shot.fromX, shot.fromY) + Vector2.ONE * 0.5) * cell
	var target: Dictionary = Display.find_unit(state, shot.targetId)
	var destination: Vector2 = Vector2(shot.toX, shot.toY) + Vector2.ONE * 0.5
	if not target.is_empty():
		destination = Display.center(target)
	var end: Vector2 = origin + destination * cell
	var progress: float = clampf((state.elapsed - shot.startedAt) / shot.duration, 0, 1)
	var point: Vector2 = start.lerp(end, 0.55 if reduced else progress)
	var direction: Vector2 = start.direction_to(end)
	var side: Vector2 = direction.orthogonal()
	var color: Color = COLORS[shot.kind]
	var tail: Vector2 = point - direction * minf(cell * 0.65, point.distance_to(start))
	canvas.draw_line(start if reduced else tail, end if reduced else point, Color(color, 0.65), 2, true)
	match shot.kind:
		"arrow":
			canvas.draw_line(point - direction * cell * 0.26, point, color, 2, true)
			canvas.draw_colored_polygon(PackedVector2Array([point + direction * cell * 0.17,
				point + side * cell * 0.075, point - side * cell * 0.075]), color)
		"fireball":
			canvas.draw_colored_polygon(PackedVector2Array([point - direction * cell * 0.43,
				point + side * cell * 0.11, point - side * cell * 0.11]), Color("#f47d31"))
			canvas.draw_circle(point, cell * 0.17, Color(color, 0.35), true, -1, true)
			canvas.draw_circle(point, cell * 0.11, color, true, -1, true)
			canvas.draw_circle(point + direction * cell * 0.03, cell * 0.055, Color("#fff1b6"), true, -1, true)
		"bolt":
			canvas.draw_circle(point, cell * 0.16, Color(color, 0.35), true, -1, true)
			canvas.draw_colored_polygon(PackedVector2Array([point + direction * cell * 0.14,
				point + side * cell * 0.075, point - direction * cell * 0.14, point - side * cell * 0.075]), color)


func _burst(canvas: Control, point: Vector2, radius: float, hit: Dictionary, color: Color) -> void:
	if hit.kind == "slash":
		canvas.draw_arc(point, radius, hit.angle - 1.2, hit.angle + 1.2, 18, color, 3.5, true)
		return
	canvas.draw_arc(point, radius, 0.0, TAU, 30, color, 2, true)
	if hit.kind == "heal":
		for axis: Vector2 in [Vector2.RIGHT, Vector2.UP]:
			canvas.draw_line(point - axis * radius * 0.5, point + axis * radius * 0.5, color, 3, true)
	else:
		for i in 8:
			var ray: Vector2 = Vector2.RIGHT.rotated(i * TAU / 8) * radius
			canvas.draw_line(point + ray * 0.65, point + ray * 1.4, color, 2, true)
