extends RefCounted

const FORESHORTENING: float = 0.7071067811865476
const FLOOR_ASPECT = Vector2(1.0, FORESHORTENING)
static var _unit_rings: Dictionary = {}


static func color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value
	return Color.from_string(str(value), fallback)


static func ellipse_points(at: Vector2, radii: Vector2, steps: int = 48,
		start: float = 0.0, end: float = TAU) -> PackedVector2Array:
	if start == 0.0 and end == TAU:
		if not _unit_rings.has(steps):
			var ring: PackedVector2Array = []
			for i in range(steps):
				ring.append(Vector2.from_angle(i * TAU / steps))
			ring.append(ring[0])
			_unit_rings[steps] = ring
		var unit_ring: PackedVector2Array = _unit_rings[steps]
		return Transform2D(Vector2(radii.x,0), Vector2(0,radii.y), at) * unit_ring
	var points: PackedVector2Array = []
	for index in range(steps + 1):
		points.append(at + Vector2.from_angle(lerpf(start, end, float(index) / steps)) * radii)
	return points


static func ellipse(canvas: CanvasItem, at: Vector2, radii: Vector2, fill: Color,
		edge: Color = Color.TRANSPARENT, width: float = 1.0, steps: int = 48) -> void:
	if radii.x <= 0.0 or radii.y <= 0.0:
		return
	var points: PackedVector2Array = ellipse_points(at, radii, steps)
	if fill.a > 0.0:
		points.resize(steps)
		canvas.draw_colored_polygon(points, fill)
		points.append(points[0])
	if edge.a > 0.0:
		canvas.draw_polyline(points, edge, width, true)


static func caption(canvas: Control, baseline: Vector2, content: String, tint: Color,
		font_size: int) -> void:
	if content.is_empty():
		return
	var font: Font = canvas.get_theme_default_font()
	var at: Vector2 = baseline - Vector2(font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT,
		-1, font_size).x * 0.5, 0)
	canvas.draw_string_outline(font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
		3, Color("#18171e"))
	canvas.draw_string(font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)


static func venue(canvas: CanvasItem, field) -> void:
	var scale_px: float = field.field_scale
	var at: Vector2 = field.center
	var radius_px: float = field.radius * scale_px
	canvas.draw_rect(Rect2(Vector2.ZERO, field.size), Color("#14131b"))
	for row in range(3, -1, -1):
		var rim: float = radius_px + (row + 1) * scale_px * 0.35
		var tier: Vector2 = at - Vector2(0, row * 3.0)
		ellipse(canvas, tier + Vector2(0, 9), FLOOR_ASPECT * rim,
			Color("#17171e"), Color("#38343e"))
		ellipse(canvas, tier, FLOOR_ASPECT * rim,
			Color("#282730") if row % 2 else Color("#302d36"), Color("#514852"))
		var joints: PackedVector2Array = []
		for index in range(46):
			var direction: Vector2 = Vector2.from_angle(index * TAU / 46.0 + (row % 2) * 0.07)
			direction *= FLOOR_ASPECT
			joints.append(tier + direction * rim)
			joints.append(tier + direction * (rim - scale_px * 0.33))
		canvas.draw_multiline(joints, Color("#1c1922"), 1.5)
	ellipse(canvas, at + Vector2(0, scale_px * 0.23), FLOOR_ASPECT * (radius_px + 2),
		Color("#242026"), Color("#8b7355"))
	for layer in range(10, 0, -1):
		var fraction: float = layer / 10.0
		ellipse(canvas, at - Vector2(0.15, 0.11) * radius_px * (1.0 - fraction),
			FLOOR_ASPECT * radius_px * fraction, Color("#57473b").lerp(Color("#8e795a"), 1 - fraction))
	ellipse(canvas, at, FLOOR_ASPECT * radius_px, Color.TRANSPARENT, Color("#baa175"))
	for index in range(220):
		var grain: Vector2 = Vector2(fposmod(index * 173.17, 997.0) / 498.5 - 1.0,
			fposmod(index * 79.31, 991.0) / 495.5 - 1.0)
		if grain.length_squared() < 0.96:
			canvas.draw_rect(Rect2(at + grain * FLOOR_ASPECT * radius_px, Vector2(1 + index % 3, 1)),
				Color("#d1b98629") if index % 3 else Color("#211c2336"))
	for fraction: float in [0.28, 0.65, 0.94]:
		ellipse(canvas, at, FLOOR_ASPECT * radius_px * fraction, Color.TRANSPARENT, Color("#ddc79032"))
	for index in range(8):
		var direction: Vector2 = Vector2.from_angle(index * TAU / 8.0) * FLOOR_ASPECT * radius_px
		canvas.draw_line(at + direction * 0.29, at + direction * 0.62, Color("#d9c18940"), 1.5, true)
	for offset: float in [0.0, PI / 4.0]:
		var inlay: PackedVector2Array = ellipse_points(at, FLOOR_ASPECT * radius_px * 0.27,
			4, offset, offset + TAU)
		canvas.draw_polyline(inlay, Color("#d6bd893b"), 1.0, true)
	for index in range(8):
		_gate(canvas, field, -PI * 0.5 + index * TAU / 8.0, index == 0)


static func _gate(canvas: CanvasItem, field, angle: float, large: bool) -> void:
	var at: Vector2 = field.project(Vector2.from_angle(angle) * field.radius * 1.08)
	var unit: float = field.field_scale * (0.85 if large else 0.58)
	var opening: PackedVector2Array = ellipse_points(at - Vector2(0, unit * 0.45),
		Vector2(0.55, 0.55) * unit, 12, PI, TAU)
	opening.append(at + Vector2(0.55, 0.18) * unit)
	opening.append(at + Vector2(-0.55, 0.18) * unit)
	canvas.draw_colored_polygon(opening, Color("#17171e"))
	opening.append(opening[0])
	canvas.draw_polyline(opening, Color("#9b8764"), 1.7, true)
	for bar in range(-2, 3):
		var x: float = bar * 0.16 * unit
		canvas.draw_line(at + Vector2(x, -0.83 * unit), at + Vector2(x, 0.16 * unit),
			Color("#4c4750"), 1.5, true)
	for side: float in [-1.0, 1.0]:
		var torch: Vector2 = at + Vector2(side * 0.85, -0.5) * unit
		for layer in range(5, 0, -1):
			ellipse(canvas, torch, Vector2.ONE * unit * layer * 0.15, Color("#ec8b4020"),
				Color.TRANSPARENT, 1.0, 16)
		canvas.draw_line(torch, torch + Vector2(0, 0.65 * unit), Color("#47332b"), 3, true)


static func flames(field) -> void:
	for index in range(8):
		var angle: float = -PI * 0.5 + index * TAU / 8.0
		var at: Vector2 = field.project(Vector2.from_angle(angle) * field.radius * 1.08)
		var unit: float = field.field_scale * (0.85 if index == 0 else 0.58)
		for side: float in [-1.0, 1.0]:
			var torch: Vector2 = at + Vector2(side * 0.85, -0.5) * unit
			var flicker: float = 1.0 + sin(field.sim_time * 11.0 + angle * 9.0 + side) * 0.12
			ellipse(field,torch,Vector2(0.13,0.28)*unit*flicker,Color("#e8944a"),Color.TRANSPARENT,1,16)
			ellipse(field,torch,Vector2(0.07,0.14)*unit*flicker,Color("#ffe5a1"),Color.TRANSPARENT,1,12)


static func preview_text(field: Control, message: String, aim: Vector2, hover: bool) -> void:
	var paragraph: TextParagraph = TextParagraph.new()
	var font: Font = field.get_theme_default_font()
	paragraph.width = maxf(1, minf(field.size.x - 24, 460))
	paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(message,font,14)
	var panel: Vector2 = Vector2(paragraph.width+12,paragraph.get_size().y+8)
	var y: float = field.size.y-panel.y-4 if hover and aim.y < field.size.y/2 else 4.0
	var pos: Vector2 = Vector2((field.size.x-panel.x)/2,maxf(0,y))
	field.draw_rect(Rect2(pos,panel),Color("#18171eeb"))
	paragraph.draw(field.get_canvas_item(),pos+Vector2(6,4),Color("#f8e5be"))


static func fighter_ground(field, fighter: Dictionary, selected: String, supported: String) -> void:
	var at: Vector2 = field.project(field.point_of(fighter))
	var actor: float = field.actor_scale(fighter)
	ellipse(field, at + Vector2(0, 3), Vector2(17, 6) * actor, Color("#14111666"),
		Color.TRANSPARENT, 1.0, 24)
	if fighter.hp <= 0:
		return
	if fighter.id == selected or fighter.id == supported:
		var ring_color: Color = Color("#f2d18a") if fighter.id == selected else Color("#89c4ac")
		ellipse(field, at, Vector2(21, 9) * actor, Color.TRANSPARENT, ring_color, 1.6, 24)
	var angle: float = fighter.facing
	var pose: String = fighter.pose
	var tint: Color = Color("#e6d2a099")
	if pose in ["block", "parry"]:
		tint = Color("#9ac4d8") if pose == "block" else Color("#f7dfa1")
		field.draw_polyline(ellipse_points(at, FLOOR_ASPECT * 24 * actor, 12,
			angle - 0.7, angle + 0.7), tint, 2, true)
	var triangle: PackedVector2Array = []
	for point: Vector2 in [Vector2(31, 0), Vector2(23, -3), Vector2(23, 3)]:
		triangle.append(at + point.rotated(angle) * FLOOR_ASPECT * actor)
	field.draw_colored_polygon(triangle, tint)


static func fighter_status(field, fighter: Dictionary) -> void:
	if fighter.hp <= 0:
		return
	var at: Vector2 = field.visual_position(fighter)
	var actor: float = field.actor_scale(fighter)
	if field.sim_time < float(fighter.get("rootedUntil", -INF)):
		ellipse(field, at, Vector2(18, 7) * actor, Color.TRANSPARENT, Color("#a4e3d5"), 2, 24)
		caption(field, at + Vector2(0, 29 * actor), "定身", Color("#a4e3d5"), 11)
	var buffs: Array = fighter.get("buffs", [])
	if not buffs.is_empty():
		var tint: Color = Color("#f0c36d")
		var label: String = "✦".repeat(buffs.size())
		for buff: Dictionary in buffs:
			if buff.kind == "weakness":
				tint = Color("#bd9ce1")
			elif buff.kind == "fury":
				label = "狂熱"
				tint = Color("#f7d498")
				break
		caption(field, at + Vector2(0, 17 * actor), label, tint, 11)
