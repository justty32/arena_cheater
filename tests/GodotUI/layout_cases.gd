extends SceneTree
## Run independently with --script res://tests/GodotUI/layout_cases.gd.

const Arena = preload("res://src/ui/arena/arena_view.gd")
const Store = preload("res://src/ui/arena/layout/layout_store.gd")
const InputConfig = preload("res://src/ui/input/input_config.gd")

var _viewport: SubViewport
var _checks := 0
var _failures := 0
var _frames := 0


func _initialize() -> void:
	_run.call_deferred()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 500:
		printerr("Layout cases timed out")
		quit(1)
	return false


func _run() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 720)
	root.add_child(_viewport)
	_viewport.notify_mouse_entered()
	var arena := Arena.new()
	_viewport.add_child(arena)
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout = arena.layout_host
	var path := "user://layout-cases-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check_load_fallbacks(path)
	layout.save_path = path
	layout.input_config = InputConfig.new()
	arena.field.input_config = layout.input_config
	layout.reset_layout()
	await _settle()
	if arena.pregame_open():
		var cancel_setup := InputEventKey.new()
		cancel_setup.keycode = KEY_ESCAPE
		cancel_setup.pressed = true
		arena.pregame.push_input(cancel_setup,true)
		await _settle()
	_check(not arena.pregame_open(),"layout input is reachable after canceling the launch draft")

	var field: Control = arena.field
	var bottom: Control = layout._panels.bottom
	var side: Control = layout._panels.side
	var cards = layout._panels.cards
	var payment = layout._panels.payment
	var inspector = layout._panels.inspector
	var opponents = layout._panels.opponents
	_check(layout._panels.size() == Store.DEFAULTS.size()
		and opponents.get_parent() == side.body and opponents.body.is_ancestor_of(arena.opponent_panel),
		"opponent HUD is a registered and docked information module")
	var cards_row: Control = arena.hand.cards_row
	var selections: Array[Dictionary] = []
	arena.field.targeted.connect(func(target: Dictionary): selections.append(target))
	_check(cards.body.is_ancestor_of(cards_row) and cards_row.get_child_count() > 0,
		"original hand row remains populated inside its new module")

	for resolution in [Vector2i(390, 844), Vector2i(1280, 720),
			Vector2i(1920, 1080), Vector2i(2560, 1080)]:
		_viewport.size = resolution
		await _settle()
		var screen := Rect2(Vector2.ZERO, Vector2(resolution))
		_check(screen.encloses(bottom.get_global_rect()) and screen.encloses(side.get_global_rect()),
			"dock frames fit %s" % resolution)
		_check(not field.get_global_rect().intersects(bottom.get_global_rect())
			and not field.get_global_rect().intersects(side.get_global_rect()),
			"default panels leave the whole field unobstructed at %s" % resolution)
		_check(field.size.x > 200 and field.size.y > 200, "field has usable area at %s" % resolution)
		var previous_field := field.get_global_rect()
		var expanded_bottom := bottom.get_global_rect()
		var saved_bottom: Rect2 = layout._items.bottom.rect
		_click(layout._panels.bottom.collapse_button)
		await _settle()
		_check(not cards_row.is_visible_in_tree(), "collapsed dock hides its child controls")
		var expanded_field := field.get_global_rect()
		_check(expanded_field.size.y > previous_field.size.y + 40.0
			and is_equal_approx(bottom.get_global_rect().end.y, expanded_bottom.end.y),
			"collapsed dock stays at the bottom and releases field space at %s" % resolution)
		var reclaimed := Vector2(previous_field.get_center().x,
			(previous_field.end.y + expanded_field.end.y) * 0.5)
		_check(expanded_field.has_point(reclaimed) and not previous_field.has_point(reclaimed),
			"the field covers the reclaimed area at %s" % resolution)
		var previous_selections := selections.size()
		var previous_zoom: float = arena.field.zoom
		_motion(reclaimed, 0)
		_button(reclaimed, MOUSE_BUTTON_LEFT, true)
		_button(reclaimed, MOUSE_BUTTON_LEFT, false)
		_check(selections.size() == previous_selections + 1,
			"field accepts clicks in reclaimed area at %s" % resolution)
		_button(reclaimed, MOUSE_BUTTON_WHEEL_UP, true)
		_button(reclaimed, MOUSE_BUTTON_WHEEL_UP, false)
		_check(arena.field.zoom > previous_zoom, "field accepts wheel input in reclaimed area at %s" % resolution)
		arena.field.reset_camera()
		_check(Store.read(path).items.bottom.rect == saved_bottom,
			"folding keeps the expanded rectangle in storage")
		_click(layout._panels.bottom.collapse_button)
		await _settle()
		_check(cards_row.is_visible_in_tree(), "expanded dock restores the same row")
		_check(bottom.get_global_rect() == expanded_bottom and field.get_global_rect() == previous_field,
			"expanding restores the previous dock and field rectangles")
		layout.ensure_module("opponents")
		await _settle()
		var opponent_title: Vector2 = _title(opponents)
		var dock_clip: Rect2 = side.scroll.get_global_rect()
		var opponent_rect: Rect2 = opponents.get_global_rect()
		_check(screen.has_point(opponent_title) and dock_clip.has_point(opponent_title),
			"opponent module header reachable at %s (title=%s panel=%s dock clip=%s scroll=%s)" % [
				resolution,opponent_title,opponent_rect,dock_clip,side.scroll.scroll_vertical])

	_viewport.size = Vector2i(1280, 720)
	await _settle()
	layout.set_editing(true)
	await _settle()
	var field_width := field.size.x
	_click(layout._panels.side.collapse_button)
	await _settle()
	_check(field.size.x > field_width and not field.get_global_rect().intersects(side.get_global_rect()),
		"collapsed desktop side leaves room for a wider field")
	_click(layout._panels.side.collapse_button)
	await _settle()
	var before := bottom.position
	var child_before: Vector2 = cards.get_global_rect().position
	layout.input_config.values.drag_threshold = 30.0
	_drag(_title(bottom), _title(bottom) + Vector2(12, -8))
	_check(bottom.position == before, "below-threshold drag leaves the frame in place")
	var alternate := InputEventMouseButton.new()
	alternate.button_index = MOUSE_BUTTON_MIDDLE
	_check(layout.input_config.rebind("pan", alternate), "pan can be rebound for layout gestures")
	_drag(_title(bottom), _title(bottom) + Vector2(30, -64))
	_check(bottom.position == before, "old pan binding no longer moves frames")
	_drag(_title(bottom), _title(bottom) + Vector2(30, -64), MOUSE_BUTTON_MIDDLE)
	_check(bottom.position != before, "configured pan moves the frame")
	_check((cards.get_global_rect().position - child_before).is_equal_approx(bottom.position - before),
		"moving an outer frame also moves its child")
	layout.input_config.values.drag_threshold = 6.0
	var cancel_key := InputEventKey.new()
	cancel_key.keycode = KEY_G
	cancel_key.pressed = true
	_check(layout.input_config.rebind("cancel", cancel_key), "layout cancel can be rebound")
	var drag_origin := _title(bottom)
	var committed_position := bottom.position
	_motion(drag_origin, 0)
	_button(drag_origin, MOUSE_BUTTON_MIDDLE, true)
	_motion(drag_origin + Vector2(0, -32), MOUSE_BUTTON_MASK_MIDDLE)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	_viewport.push_input(escape, true)
	_motion(drag_origin + Vector2(0, -56), MOUSE_BUTTON_MASK_MIDDLE)
	_check(bottom.position.y < committed_position.y - 40.0, "old Escape binding leaves the layout drag active")
	_viewport.push_input(cancel_key, true)
	_check(bottom.position.is_equal_approx(committed_position), "rebound cancel restores the frame position")
	_button(drag_origin + Vector2(0, -56), MOUSE_BUTTON_MIDDLE, false)

	await _settle()
	var resize_from := _center(cards.grip)
	var old_size: Vector2 = cards.size
	_drag(resize_from, resize_from + Vector2(-30, -28), MOUSE_BUTTON_MIDDLE)
	_check(cards.size.x < old_size.x and cards.size.y < old_size.y, "docked module resizes independently")
	_check(cards.get_parent() == layout._panels.bottom.body, "resize keeps the module docked")
	layout._choose_option(75, "bottom")
	layout._choose_option(75, "cards")
	layout.set_ui_scale(0.75)
	_check(is_equal_approx(cards.scroll.scale.x, 0.75), "combined scale honors the readability floor")
	layout.set_ui_scale(1.5)
	layout._choose_option(150, "cards")
	_check(is_equal_approx(cards.scroll.scale.x, 1.6875), "global, parent, and module scales multiply")

	_drag(_title(cards), Vector2(120, 155), MOUSE_BUTTON_MIDDLE)
	_check(cards.get_parent() == layout._surface, "dragging outside the original dock detaches a module")
	await _settle()
	var destination: Vector2 = _title(payment) + Vector2(payment.size.x * 0.54, 0)
	_drag(_title(cards), destination, MOUSE_BUTTON_MIDDLE)
	_check(cards.get_parent() == layout._panels.bottom.body, "dragging into the original dock reattaches")
	_check(layout._items.cards.order > layout._items.payment.order, "drop position reorders siblings")

	layout._toggle_collapsed("inspector")
	layout.ensure_module("detail")
	_check(inspector.scroll.visible, "detail alias opens the inspector")
	layout._choose_option(1, "cards")
	_click(cards.collapse_button)
	_check(not cards.scroll.visible, "floating module can collapse")
	var saved := Store.read(path)
	_check(saved.items.cards.parent == "" and saved.items.cards.collapsed
		and saved.items.cards.scale == 1.5 and saved.scale == 1.5,
		"persistence keeps docking, order, scale, and collapse state")
	_check(saved.items.cards.order == layout._items.cards.order
		and saved.items.cards.rect == layout._items.cards.rect, "persistence keeps relative rectangle and order")
	_viewport.size = Vector2i(390, 844)
	await _settle()
	var small := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	_check(small.encloses(cards.collapse_button.get_global_rect()), "floating restore control is rescued on resize")
	layout.reset_layout()
	_check(layout.get_ui_scale() == 1.0 and cards.get_parent() == layout._panels.bottom.body
		and not layout._items.cards.collapsed, "full reset restores defaults")
	layout.save_path = path + "/impossible.json"
	var errors: Array[String] = []
	layout.message.connect(func(text: String): errors.append(text))
	layout.set_ui_scale(1.25)
	_check(errors.size() == 1, "save failure emits a message")
	DirAccess.remove_absolute(path)
	print("Layout cases: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 or _checks == 0 else 0)


func _check_load_fallbacks(path: String) -> void:
	var defaults := Store.read(path)
	_check(defaults.items.size() == Store.DEFAULTS.size() and defaults.scale == 1.0
		and defaults.items.cards == Store.default_item("cards"), "missing layout uses defaults")

	_write_fixture(path, JSON.stringify({
		"version": Store.VERSION + 1, "scale": 2.0,
		"items": {"cards": {"collapsed": true}},
	}))
	_check(Store.read(path) == defaults, "unknown layout version uses defaults")

	_write_fixture(path, JSON.stringify({
		"version": Store.VERSION, "scale": 1.5,
		"items": {
			"cards": {"rect": [0.1, 0.2, -0.3, 0.4], "collapsed": true},
			"payment": {"rect": [0.1, "bad", 0.3, 0.4]},
			"side": {"rect": [2.0, -1.0, 0.3, 0.4]},
		},
	}))
	var decoded := Store.read(path)
	_check(decoded.items.cards.rect == defaults.items.cards.rect
		and decoded.items.payment.rect == defaults.items.payment.rect,
		"invalid sizes and nonnumeric coordinates use default rectangles")
	_check(decoded.items.cards.collapsed and decoded.scale == 1.5,
		"valid fields survive an invalid rectangle")
	_check(decoded.items.side.rect == Rect2(1.0, 0.0, 0.3, 0.4),
		"off-screen relative coordinates are clamped")

	_write_fixture(path, "{\"version\": 1, \"items\": [broken")
	_check(Store.read(path) == defaults, "malformed layout text uses defaults")


func _write_fixture(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "layout fixture can be written")
	if file != null:
		file.store_string(content)
		file.close()


func _settle() -> void:
	for i in range(5):
		await process_frame


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: ", label)


func _title(panel: Control) -> Vector2:
	var handle := panel.get_node("Header/Title") as Control
	return handle.get_global_rect().position + Vector2(10, 15)


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _click(control: Control) -> void:
	var at := _center(control)
	_motion(at, 0)
	_button(at, MOUSE_BUTTON_LEFT, true)
	_button(at, MOUSE_BUTTON_LEFT, false)


func _drag(from: Vector2, to: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_motion(from, 0)
	_button(from, button, true)
	_motion(to, 1 << (button - 1))
	_button(to, button, false)


func _motion(at: Vector2, mask: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = mask
	_viewport.push_input(event, true)


func _button(at: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = down
	event.button_mask = 1 << (button - 1) if down else 0
	_viewport.push_input(event, true)
