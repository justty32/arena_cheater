extends Control

signal unit_selected(id: String)

const Rules = preload("res://src/Classic/battle_engine.gd")
const Display = preload("classic_display.gd")
const Effects = preload("classic_effects.gd")
const GOLD = Color("#edce90")
const SIDE = Rules.BOARD_SIZE
const FLAGS = ["Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ"]

var _state: Dictionary
var _selected: String
var _motion_reduced: bool
var _effects: Effects = Effects.new()
var _pieces: Dictionary[String, Button] = {}


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_place_buttons)


func set_reduced_motion(value: bool) -> void:
	_motion_reduced = value
	queue_redraw()


func reset_effects() -> void:
	_effects.reset()
	for button: Button in _pieces.values():
		remove_child(button)
		button.queue_free()
	_pieces.clear()


func present(state: Dictionary, selected: String) -> void:
	_state = state
	_selected = selected
	if _pieces.is_empty():
		for unit: Dictionary in state.units:
			var button: Button = Button.new()
			button.name = unit.id
			button.flat = true
			button.self_modulate = Color.TRANSPARENT
			button.accessibility_name = Display.unit_title(unit)
			button.pressed.connect(_pick.bind(unit.id))
			button.focus_entered.connect(queue_redraw)
			button.focus_exited.connect(queue_redraw)
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			add_child(button)
			_pieces[unit.id] = button
	_place_buttons()
	_effects.capture(state)
	queue_redraw()


func _pick(id: String) -> void:
	unit_selected.emit(id)


func _cell() -> float:
	return maxf(1.0, floorf((minf(size.x, size.y) - 32.0) / SIDE))


func _origin(cell: float) -> Vector2:
	return ((size - Vector2.ONE * SIDE * cell) * 0.5 + Vector2(8, 8)).floor()


func _place_buttons() -> void:
	if _pieces.is_empty():
		return
	var cell: float = _cell()
	var origin: Vector2 = _origin(cell)
	for unit: Dictionary in _state.units:
		var button: Button = _pieces[unit.id]
		button.visible = unit.hp > 0
		button.disabled = not button.visible
		button.size = Vector2.ONE * cell * 0.92
		button.position = origin + Display.center(unit) * cell - button.size * 0.5
		button.tooltip_text = "%s · 生命 %d / %d" % [Display.unit_title(unit), ceili(unit.hp), unit.maxHp]


func _draw() -> void:
	if _state.is_empty():
		return
	var cell: float = _cell()
	var origin: Vector2 = _origin(cell)
	var font: Font = get_theme_default_font()
	var area: Rect2 = Rect2(origin, Vector2.ONE * cell * SIDE)
	draw_rect(area.grow(4.0), Color("#727459"))
	for y in SIDE:
		for x in SIDE:
			var tile: Rect2 = Rect2(origin + Vector2(x, y) * cell, Vector2.ONE * cell)
			draw_rect(tile, Color("#3b4836") if (x + y) % 2 == 0 else Color("#2c382b"))
		_caption(font, origin + Vector2((y + 0.5) * cell, -5), String.chr(65 + y), 12, GOLD)
		_caption(font, origin + Vector2(-13, (y + 0.5) * cell + 4), str(SIDE - y), 12, GOLD)
	var selected_target: String = ""
	for unit: Dictionary in _state.units:
		if unit.hp <= 0:
			continue
		var target: Dictionary = Display.target_of(_state, unit)
		if target.is_empty():
			continue
		var active: bool = unit.id == _selected
		if active:
			selected_target = target.id
		draw_dashed_line(origin + Display.center(unit) * cell, origin + Display.center(target) * cell,
			Color(GOLD, 0.9 if active else 0.35), 2.0 if active else 1.0, cell * 0.09)
	for unit: Dictionary in _state.units:
		if unit.hp > 0:
			_draw_piece(unit, origin + Display.center(unit) * cell, cell, selected_target, font)
	_effects.paint(self, _state, origin, cell, _motion_reduced, font)
	if _state.status == "finished":
		draw_rect(area, Color("#101a15cf"))
		var middle: Vector2 = area.get_center()
		_caption(font, middle, Display.result_title(_state), 25, GOLD)
		_caption(font, middle + Vector2(0, 30), "交戰 %s · 暗中介入 %d 次" % [
			Display.format_time(_state.elapsed), _state.cheatCount], 15, Color.WHITE)


func _draw_piece(unit: Dictionary, point: Vector2, cell: float, target: String, font: Font) -> void:
	var frame: Rect2 = Rect2(point - Vector2.ONE * cell * 0.46, Vector2.ONE * cell * 0.92)
	var color: Color = Display.TEAM_COLORS[unit.team]
	if unit.id == _selected or unit.id == target:
		draw_rect(frame, GOLD if unit.id == _selected else Color("#ed9772"), false, 2.0)
	if _pieces[unit.id].has_focus():
		draw_rect(frame.grow(-3.0), Color.WHITE, false, 1.0)
	var hit: float = maxf(0.0, unit.hitUntil - _state.elapsed)
	if hit > 0.0 and not _motion_reduced:
		point.x += sin((0.35 - hit) * 65.0) * hit * cell * 0.13
	var badge: Vector2 = point - Vector2(0, cell * 0.08)
	var radius: float = cell * 0.27
	draw_circle(badge, radius, Color("#854f40") if hit > 0.0 else color.darkened(0.78), true, -1, true)
	draw_arc(badge, radius, 0.0, TAU, 32, color, 1.8, true)
	var role: String = Rules.ROLE_NAMES[unit.role]
	_caption(font, badge + Vector2(0, cell * 0.065), role.left(1), clampi(int(cell * 0.25), 10, 24), color)
	_caption(font, badge + Vector2(-cell * 0.31, 0), FLAGS[unit.team], clampi(int(cell * 0.17), 9, 16), color)
	var bar_width: float = cell * 0.72
	for i in Display.RESOURCE_KEYS.size():
		var limit: float = unit[Display.RESOURCE_MAX_KEYS[i]]
		var value: float = unit[Display.RESOURCE_KEYS[i]]
		var bar: Rect2 = Rect2(point + Vector2(-bar_width * 0.5, cell * (0.22 + 0.064 * i)),
			Vector2(bar_width, maxf(1.5, cell * 0.036)))
		draw_rect(bar, Color("#101812"))
		bar.size.x *= clampf(value / maxf(1.0, limit), 0.0, 1.0)
		draw_rect(bar, Display.RESOURCE_COLORS[i])
	if unit.action.kind in ["attack", "power", "cast"]:
		var progress: float = Display.action_progress(unit.action)
		draw_arc(badge, radius + 2, -PI / 2, -PI / 2 + TAU * progress, 32,
			Color("#ff9b45") if unit.action.kind == "cast" else GOLD, 2.0, true)
	if _state.status != "ready":
		_caption(font, point - Vector2(0, cell * 0.32), Display.action_label(_state, unit),
			clampi(int(cell * 0.15), 9, 15), Color.WHITE)


func _caption(font: Font, baseline: Vector2, value: String, pixels: int, color: Color) -> void:
	var offset: Vector2 = Vector2(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x / 2, 0)
	draw_string_outline(font, baseline - offset, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 3, Color("#152019"))
	draw_string(font, baseline - offset, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
