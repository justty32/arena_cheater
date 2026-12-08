extends Control
## Draws a read-only snapshot of the arena. The caller owns simulation and card play.

signal cast_requested(target: Dictionary)
signal targeted(target: Dictionary)
signal card_dropped(hand_id: int, target: Dictionary)

const Paint = preload("field_paint.gd")
const Puppet = preload("field_puppet.gd")
const Effects = preload("field_effects.gd")
const Labels = preload("field_labels.gd")
var _wizards = preload("field_wizards.gd").new()
var _engine: Object
var _state: Dictionary = {}
var _selected_id: String = ""
var _card: Dictionary = {}
const Aim = preload("field_aim.gd")
var _defaults = preload("res://src/Godot/Input/input_config.gd").new()
var input_config: Object
var interaction_blocked = false:
	set(value):
		if interaction_blocked != value:
			interaction_blocked = value
			clear_interaction()
var zoom = 1.0
var pan_offset = Vector2.ZERO
var hand_id = -1
var _stones: Array = []
var preview: Dictionary = {}
var _saved = false
var _saved_target: Dictionary = {}
var _refresh_cursor = false
var _locked: Dictionary = {}
var _hover: bool = false
var _aim: Vector2
var _pointer = preload("field_pointer.gd").new()
var _venue: Node2D
var preview_message: String = ""
var _labels = Labels.new()
var center: Vector2
var field_scale: float = 1.0
var radius: float = 7.5
var throw_radius: float = 7.3
var trap_radius: float = 0.55
var rising_duration: float = 0.35
var sim_time: float = 0.0
var fighters: Array = []
var _supported_id: String = ""
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_venue = Node2D.new()
	_venue.show_behind_parent = true
	_venue.draw.connect(_draw_venue)
	add_child(_venue)
	clip_contents = true
	mouse_exited.connect(leave_field)
	resized.connect(func():
		pan_offset = pan_offset.clamp(-size*0.48,size*0.48)
		_update_projection())
	visibility_changed.connect(clear_interaction)
	_update_projection()

func present(engine, state: Dictionary, selected_id: String, card: Dictionary) -> void:
	var support: String = state.get("supportedId", "")
	var new_battle: bool = not is_same(_state, state) or float(state.get("time", 0.0)) < sim_time
	if new_battle or _supported_id != support:
		_labels.reset()
	if new_battle:
		_wizards.reset()
	if new_battle or _card.get("id") != card.get("id"):
		clear_interaction()
	_engine = engine
	_state = state
	_wizards.observe(self, state)
	_selected_id = selected_id
	_supported_id = support
	_card = card
	sim_time = state.get("time", 0.0)
	fighters = state.get("fighters", [])

	var balance: Dictionary = {} if engine == null else engine.balance
	radius = float(balance.get("arenaRadius", 7.5))
	throw_radius = radius - float(balance.get("throwInset", 0.2))
	trap_radius = float(balance.get("trapRadius", 0.55))
	rising_duration = float(balance.get("risingDuration", 0.35))
	_update_projection()
	if _refresh_cursor and is_inside_tree() and get_viewport().gui_get_hovered_control() == self:
		hover_at(get_local_mouse_position())
	else:
		_refresh_preview()
	_refresh_cursor = false

func _update_projection() -> void:
	var previous: Vector2 = center
	var previous_scale: float = field_scale
	center = Vector2(size.x * 0.5, size.y * 0.52) + pan_offset
	var radius_ratio: float = 7.5 / maxf(radius, 0.1)
	field_scale = maxf(0.01, minf((size.x - 64.0) / 20.0,
		(size.y - 78.0) / 16.6) * radius_ratio) * zoom
	if _venue != null and (previous != center or previous_scale != field_scale):
		_venue.queue_redraw()
	queue_redraw()

func point_of(data: Dictionary) -> Vector2:
	return Vector2(data.get("x", 0.0), data.get("y", 0.0))

func project(point: Vector2) -> Vector2:
	return center + point * Vector2(1.0, Paint.FORESHORTENING) * field_scale

func world_point(local: Vector2) -> Vector2:
	return (local - center) / (Vector2(1.0, Paint.FORESHORTENING) * field_scale)

func actor_scale(fighter: Dictionary) -> float:
	var heavy: bool = fighter.get("species") in ["bear", "elephant"]
	return field_scale / 38.0 * (1.13 if heavy else 1.0)

func rise_progress(fighter: Dictionary) -> float:
	return clampf(1.0 - (float(fighter.get("poseUntil", sim_time)) - sim_time)
		/ maxf(0.001, rising_duration), 0.0, 1.0)

func visual_position(fighter: Dictionary) -> Vector2:
	var at: Vector2 = project(point_of(fighter))
	var motion: Variant = fighter.get("knockback")
	if fighter.get("pose") == "airborne" and motion is Dictionary:
		var duration: float = float(motion.until) - float(motion.start)
		if duration > 0.0:
			var progress: float = clampf((sim_time - float(motion.start)) / duration, 0.0, 1.0)
			at.y -= sin(progress * PI) * 1.15 * field_scale * Paint.FORESHORTENING
	return at

func body_rect(fighter: Dictionary) -> Rect2:
	var at: Vector2 = visual_position(fighter)
	var actor: float = actor_scale(fighter)
	var pose: String = fighter.get("pose", "idle")
	if pose in ["dead", "fallen"] or (pose == "rising" and rise_progress(fighter) < 0.5):
		return Rect2(at + Vector2(-12, -24) * actor, Vector2(82, 48) * actor)
	return Rect2(at + Vector2(-19, -68) * actor, Vector2(38, 77) * actor)

func bindings():
	return input_config if input_config != null else _defaults

func setting(key: String, fallback: Variant) -> Variant:
	return bindings().values.get(key,fallback)

func reset_camera() -> void:
	zoom = 1.0
	pan_offset = Vector2.ZERO
	_update_projection()
	if _hover:
		hover_at(_aim)

func pan_by(offset: Vector2) -> void:
	pan_offset += offset
	_update_projection()

func zoom_at(at: Vector2,steps: float) -> void:
	var anchor = world_point(at)
	zoom = clampf(zoom * pow(float(setting("zoom_step",1.1)),steps),0.5,3.0)
	_update_projection()
	pan_by(at-project(anchor))
	hover_at(at)

func configure_cast(id: int, stones: Array) -> void:
	if hand_id != id:
		clear_interaction()
		_refresh_cursor = id >= 0
	hand_id = id
	_stones = stones.duplicate()
	_refresh_preview()

func select_at(at: Vector2) -> void:
	var f = Aim.pick(self,at,0)
	targeted.emit({"fighterId":f.id} if not f.is_empty() else {})

func hover_at(at: Vector2) -> void:
	_hover = true
	_aim = at
	_locked = Aim.target(self,at,_card) if not _card.is_empty() else {}
	_refresh_preview()

func _refresh_preview() -> void:
	preview = {}
	if (_hover or _saved) and not interaction_blocked and not _card.is_empty() and hand_id >= 0 and _engine != null:
		preview = Aim.inspect(_engine,_state,_card,hand_id,_stones,_locked)
	preview_message = preview.get("message","")
	queue_redraw()

func touch_target(at: Vector2) -> void:
	if _card.is_empty():
		select_at(at)
		return
	hover_at(at)
	_saved = true
	_saved_target = _locked.duplicate()

func confirm_saved_target() -> void:
	if _saved:
		_locked = _saved_target.duplicate()
		_submit()

func confirm_at(at: Vector2) -> void:
	if not _hover or not at.is_equal_approx(_aim):
		hover_at(at)
	_submit()

func _submit() -> void:
	_refresh_preview()
	if not preview.is_empty() and preview.ok:
		cast_requested.emit(_locked.duplicate())

func handle_action_event(event: InputEvent) -> bool:
	if not is_visible_in_tree() or get_viewport().gui_is_dragging():
		return false
	if get_viewport().gui_get_hovered_control() != self:
		return false
	return _pointer.handle(self,event,get_local_mouse_position())

func _gui_input(event: InputEvent) -> void:
	if get_viewport().gui_is_dragging():
		return
	if event is InputEventMouse and get_viewport().gui_get_hovered_control() != self:
		leave_field()
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		if _pointer.handle(self,event,event.position):
			accept_event()

func _can_drop_data(_at: Vector2,_data: Variant) -> bool:
	return false

func _drop_data(_at: Vector2,_data: Variant) -> void:
	pass

func _notification(what: int) -> void:
	if what in [NOTIFICATION_DRAG_BEGIN,NOTIFICATION_DRAG_END,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		clear_interaction()
	elif what == NOTIFICATION_SCROLL_BEGIN:
		leave_field()

func leave_field() -> void:
	_pointer.reset()
	_hover = false
	if _saved:
		_locked = _saved_target.duplicate()
	_refresh_preview()

func clear_interaction() -> void:
	_saved = false
	_saved_target = {}
	_locked = {}
	leave_field()

func _draw_venue() -> void:
	Paint.venue(_venue,self)

func notice_cast(_card_id: String, _target: Dictionary) -> void:
	_wizards.notice(self)

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	Paint.flames(self)
	if _state.is_empty():
		return
	var seats = _wizards.labels(self, _state)
	Effects.traps(self, _state.get("traps", []))
	Effects.preview(self,_engine,_card,preview,_aim)
	var highlighted: Array = preview.get("affected",[])
	var effects: Array = _state.get("effects", [])
	for effect: Dictionary in effects:
		Effects.area_effect(self, effect)
	for fighter: Dictionary in fighters:
		Paint.fighter_ground(self, fighter, _selected_id, _supported_id)
		if highlighted.has(fighter.id):
			var tint: Color = preview.color
			draw_rect(body_rect(fighter), tint, false, 1.2)
	var things: Array = []
	for fighter: Dictionary in fighters:
		things.append({"y": fighter.y, "fighter": fighter})
	for item: Dictionary in _state.get("items", []):
		things.append({"y": item.y, "item": item})
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.y < b.y)
	for thing: Dictionary in things:
		if thing.has("fighter"):
			Puppet.fighter(self, thing.fighter)
			Paint.fighter_status(self, thing.fighter)
		else:
			Effects.item(self, thing.item)
	for arrow: Dictionary in _state.get("arrows", []):
		Effects.arrow(self, arrow)
	_labels.paint(self, _supported_id, _wizards.reserved_rects(seats))
	_wizards.paint(self, seats)
	for effect: Dictionary in effects:
		Effects.floating_effect(self, effect)
	if not preview_message.is_empty():
		Paint.preview_text(self, preview_message, _aim, _hover)
	elif _state.get("status") == "ready":
		Paint.caption(self, Vector2(center.x, size.y - 12.0), "七位鬥士已就位 · 選擇你的贏家",
			Color("#c9bd9c"), 11)
