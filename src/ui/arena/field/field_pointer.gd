extends RefCounted
## Split from arena_field.gd and may access its private members.

var finger = -1
var start: Vector2
var last: Vector2
var selecting = false
var panning = false
var moved = false

func reset() -> void:
	finger = -1
	selecting = false
	panning = false
	moved = false

func handle(field, event: InputEvent, at: Vector2) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION or field.interaction_blocked:
		return false
	if not Rect2(Vector2.ZERO,field.size).has_point(at) or event.is_canceled():
		field.leave_field()
		return false
	if event is InputEventScreenTouch:
		if event.pressed:
			if finger != -1:
				moved = true
				return true
			start = at
			moved = false
			finger = event.index
		elif finger == event.index:
			var tap = not moved and start.distance_to(at) <= field.setting("drag_threshold",6.0)
			reset()
			if tap:
				field.touch_target(at)
		return true
	if event is InputEventScreenDrag:
		if finger == event.index and start.distance_to(at) > field.setting("drag_threshold",6.0):
			moved = true
		return false
	if finger != -1:
		return false
	if event is InputEventMouseMotion:
		if selecting or panning:
			if not moved and start.distance_to(at) > field.setting("drag_threshold",6.0):
				moved = true
			if moved and panning:
				field.pan_by(at-last)
				last = at
		if not field._hover or not at.is_equal_approx(field._aim) or (moved and panning):
			field.hover_at(at)
		return selecting or panning
	var input = field.bindings()
	if (selecting and input.matches("select",event,false)) or (panning and input.matches("pan",event,false)):
		var click = selecting and not moved and start.distance_to(at) <= field.setting("drag_threshold",6.0)
		reset()
		if click:
			field.select_at(at)
		return true
	if selecting or panning:
		return false
	selecting = input.matches("select",event)
	panning = input.matches("pan",event)
	if selecting or panning:
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
			reset()
			field.select_at(at)
			return true
		start = at
		last = at
		moved = false
		return true
	var magnify = input.matches("zoom_in",event)
	if magnify or input.matches("zoom_out",event):
		var steps: float = 1.0
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
			steps = event.factor if event.factor > 0.0 else 1.0
			if field.setting("invert_wheel",false):
				magnify = not magnify
		field.zoom_at(at,steps if magnify else -steps)
		return true
	if input.matches("confirm",event):
		field.confirm_at(at)
		return true
	return false
