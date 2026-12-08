extends Button

signal drag_started(hand_id: int)
signal drag_cancelled
signal drag_finished
var hand_id = -1
var draggable = false
var touch_down = false
var dragging = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch_down = event.pressed

func _get_drag_data(_position: Vector2) -> Variant:
	if disabled or not draggable or touch_down:
		return null
	dragging = true
	drag_started.emit(hand_id)
	var preview = Label.new()
	preview.text = text
	set_drag_preview(preview)
	return hand_id

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and is_inside_tree() and dragging:
		dragging = false
		if not get_viewport().gui_is_drag_successful():
			drag_cancelled.emit()
		drag_finished.emit()
