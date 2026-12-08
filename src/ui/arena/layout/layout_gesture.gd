extends RefCounted
## Captures the configured mouse gesture from a title or resize handle.
## Split from arena_layout.gd and may access its private members.

const PanelView = preload("layout_panel.gd")
const Store = preload("layout_store.gd")

var _layout
var _geometry
var _gesture: Dictionary = {}


func _init(layout: Control, geometry: RefCounted) -> void:
	_layout = layout
	_geometry = geometry


func begin(event: InputEvent, id: String, resizing: bool) -> void:
	if not _layout.is_editing() or not _gesture.is_empty() or not event is InputEventMouseButton:
		return
	if event.button_index >= MOUSE_BUTTON_WHEEL_UP and event.button_index <= MOUSE_BUTTON_WHEEL_RIGHT:
		return
	var config = _layout.input_config
	var matches: bool = config.matches("pan", event, true) if config != null 		else event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if not matches:
		return
	var panel: PanelView = _layout._panels[id]
	var handle: Control = panel.grip if resizing else panel.title_handle
	var from_canvas: Transform2D = _layout._surface.get_global_transform_with_canvas().affine_inverse()
	_gesture = {
		"id": id,
		"resize": resizing,
		"button": event.button_index,
		"start": from_canvas * (handle.get_global_transform_with_canvas() * event.position),
		"rect": Rect2(from_canvas * panel.get_global_transform_with_canvas().origin, panel.size),
		"expanded_height": _geometry.screen_rect(id, true).size.y,
		"original": _layout._items[id].duplicate(),
		"active": false,
	}
	_geometry.raise_panel(id)
	_layout.get_viewport().set_input_as_handled()


func route(event: InputEvent) -> void:
	if _gesture.is_empty():
		return
	var config = _layout.input_config
	var cancel_requested: bool = config.matches("cancel", event, true) if config != null \
		else event.is_action_pressed("ui_cancel")
	if cancel_requested:
		cancel()
	elif event is InputEventMouseMotion:
		_move(_point(event.position))
	elif event is InputEventMouseButton and not event.pressed and event.button_index == _gesture.button:
		# Release the captured button even if its binding changed during the gesture.
		_finish(_point(event.position))
	else:
		return
	_layout.get_viewport().set_input_as_handled()


func _point(canvas_position: Vector2) -> Vector2:
	var transform: Transform2D = _layout._surface.get_global_transform_with_canvas()
	return transform.affine_inverse() * canvas_position


func _move(at: Vector2) -> void:
	var delta: Vector2 = at - _gesture.start
	var threshold := 6.0
	if _layout.input_config != null:
		threshold = float(_layout.input_config.values.get("drag_threshold", 6.0))
	if not _gesture.active and delta.length() <= threshold:
		return
	var id: String = _gesture.id
	var item: Dictionary = _layout._items[id]
	if not _gesture.active:
		_gesture.active = true
		if not _gesture.resize:
			item.parent = ""
	var rect: Rect2 = _gesture.rect
	var available: Vector2 = _layout._surface.size
	if _gesture.resize:
		var minimum := Vector2(PanelView.MIN_WIDTH, PanelView.MIN_HEIGHT).min(available)
		rect.size = (rect.size + delta).clamp(minimum, available)
	else:
		rect.position += delta
		if item.collapsed:
			rect.size.y = _gesture.expanded_height
	item.rect = _geometry.relative(rect)
	_layout._arrange()
	if not _gesture.resize and _gesture.original.parent != "":
		_geometry.raise_panel(id)


func _finish(at: Vector2) -> void:
	var id: String = _gesture.id
	var active: bool = _gesture.active
	if active:
		var item: Dictionary = _layout._items[id]
		var dock: String = Store.DEFAULTS[id][1]
		if not _gesture.resize and dock != "":
			var panel: Control = _layout._panels[dock]
			if Rect2(panel.position, panel.size).has_point(at):
				_dock_at(id, dock, at)
		if item.parent == "":
			var rect: Rect2 = _geometry.screen_rect(id, true)
			if item.collapsed:
				rect.position = _geometry.screen_rect(id).position
			item.rect = _geometry.relative(rect)
	_gesture.clear()
	if active:
		_layout._arrange()
		_geometry.raise_panel(id)
		_layout._reveal_in_dock.call_deferred(id)
		_layout._save()


func _dock_at(id: String, dock: String, at: Vector2) -> void:
	var ids: Array = _geometry.children_of(dock)
	var dock_panel: PanelView = _layout._panels[dock]
	var axis := 0 if dock == "bottom" else 1
	var canvas: Vector2 = _layout._surface.get_global_transform_with_canvas() * at
	var cursor := dock_panel.body.get_global_transform_with_canvas().affine_inverse() * canvas
	var index := ids.size()
	for i in range(ids.size()):
		var panel: Control = _layout._panels[ids[i]]
		if cursor[axis] < panel.position[axis] + panel.size[axis] * 0.5:
			index = i
			break
	ids.insert(index, id)
	_layout._items[id].parent = dock
	var original: Rect2 = _gesture.original.rect
	_layout._items[id].rect = original
	_layout._items[dock].collapsed = false
	for i in range(ids.size()):
		_layout._items[ids[i]].order = i


func cancel() -> void:
	if _gesture.is_empty():
		return
	_layout._items[_gesture.id] = _gesture.original
	_gesture.clear()
	_layout._arrange()
