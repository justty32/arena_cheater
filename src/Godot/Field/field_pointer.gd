extends RefCounted

## A short stationary release commits. A scroll, a long press or a cancelled
## touch consumes that gesture until release, even if it returns to its origin.
const TAP_SLOP: float = 8.0
const HOLD_MS: int = 450
var finger: int = -1
var start: Vector2
var started_ms: int
var cancelled: bool = false
var mouse_down: bool = false


func reset() -> void:
	finger = -1
	mouse_down = false
	cancelled = false


func handle(field, event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_touch(field,event)
	elif event is InputEventScreenDrag and event.index == finger:
		var inside: bool = Rect2(Vector2.ZERO,field.size).has_point(event.position)
		if not inside or event.position.distance_to(start) > TAP_SLOP:
			cancelled = true
			field._clear_hover()
	elif finger == -1 and event is InputEventMouseMotion:
		field._set_hover(event.position)
	elif finger == -1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		field._set_hover(event.position)
		var cast: bool = mouse_down and not event.pressed and field._hover and not event.canceled
		mouse_down = event.pressed and not event.canceled
		field.accept_event()
		if cast:
			field.targeted.emit(field._target_at(event.position,field._card))


func _touch(field, event: InputEventScreenTouch) -> void:
	if event.pressed:
		if finger != -1 or mouse_down or event.canceled:
			cancelled = true
			field._clear_hover()
			return
		finger = event.index
		start = event.position
		started_ms = Time.get_ticks_msec()
		cancelled = false
		field._set_hover(start)
	elif event.index == finger:
		var short_tap: bool = Time.get_ticks_msec() - started_ms < HOLD_MS
		var cast: bool = short_tap and not cancelled and not event.canceled
		cast = cast and start.distance_to(event.position) <= TAP_SLOP
		cast = cast and Rect2(Vector2.ZERO,field.size).has_point(event.position)
		reset()
		field._clear_hover()
		if cast:
			field.accept_event()
			field.targeted.emit(field._target_at(event.position,field._card))
