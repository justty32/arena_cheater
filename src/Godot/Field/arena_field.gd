extends Control
## Draws a read-only snapshot of the arena. The caller owns simulation and card play.

signal targeted(target: Dictionary)
signal card_dropped(hand_id: int, target: Dictionary)

const Paint = preload("field_paint.gd")
const Puppet = preload("field_puppet.gd")
const Effects = preload("field_effects.gd")
const Labels = preload("field_labels.gd")

var _engine: Object
var _state: Dictionary = {}
var _selected_id: String = ""
var _card: Dictionary = {}
var _drag_card: Dictionary = {}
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
var _depth_order: Array = []
var _supported_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_venue = Node2D.new()
	_venue.show_behind_parent = true
	_venue.draw.connect(_draw_venue)
	add_child(_venue)
	clip_contents = true
	mouse_exited.connect(_clear_hover)
	resized.connect(_update_projection)
	visibility_changed.connect(_clear_gesture)
	_update_projection()


func present(engine, state: Dictionary, selected_id: String, card: Dictionary) -> void:
	var support: String = state.get("supportedId", "")
	var new_battle: bool = not is_same(_state, state) or float(state.get("time", 0.0)) < sim_time
	if new_battle or _supported_id != support:
		_labels.reset()
	if new_battle or _card.get("id") != card.get("id"):
		_clear_gesture()
	_engine = engine
	_state = state
	_selected_id = selected_id
	_supported_id = support
	_card = card
	sim_time = state.get("time", 0.0)
	fighters = state.get("fighters", [])
	_depth_order = fighters.duplicate()
	_depth_order.sort_custom(_nearer)
	var balance: Dictionary = {} if engine == null else engine.balance
	radius = float(balance.get("arenaRadius", 7.5))
	throw_radius = radius - float(balance.get("throwInset", 0.2))
	trap_radius = float(balance.get("trapRadius", 0.55))
	rising_duration = float(balance.get("risingDuration", 0.35))
	if not _drag_card.is_empty():
		_drag_card = _card_for_hand(_drag_hand_id)
	_update_projection()


func _update_projection() -> void:
	var previous: Vector2 = center
	var previous_scale: float = field_scale
	center = Vector2(size.x * 0.5, size.y * 0.53)
	var radius_ratio: float = 7.5 / maxf(radius, 0.1)
	field_scale = maxf(0.01, minf((size.x - 40.0) / 19.0,
		(size.y - 35.0) / 14.5) * radius_ratio)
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


func _nearer(a: Dictionary, b: Dictionary) -> bool:
	return float(a.y) > float(b.y)


func _target_at(local: Vector2, active_card: Dictionary) -> Dictionary:
	var point: Vector2 = world_point(local)
	var target: Dictionary = {"x": point.x, "y": point.y}
	var include_dead: bool = active_card.get("target") == "fighter"
	for padding: float in [0.0, 8.0]:
		for fighter: Dictionary in _depth_order:
			if not include_dead and float(fighter.hp) <= 0.0:
				continue
			var body: Rect2 = body_rect(fighter)
			if padding > 0.0:
				body = body.grow_individual(maxf(0.0, 14.0 - body.size.x * 0.5),
					2.0, maxf(0.0, 14.0 - body.size.x * 0.5), 4.0)
			if body.has_point(local):
				target["fighterId"] = fighter.id
				return target
	return target


func _gui_input(event: InputEvent) -> void:
	_pointer.handle(self,event)


var _drag_hand_id: int = 0


func _card_for_hand(hand_id: int) -> Dictionary:
	if _engine == null or _state.get("status") == "finished" or _state.get("pendingDeliberation") != null:
		return {}
	for hand_entry: Dictionary in _state.get("hand", []):
		if hand_entry.id == hand_id:
			return _engine.cards.get(hand_entry.cardId, {})
	return {}


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_INT:
		_clear_hover()
		return false
	_drag_hand_id = data
	_drag_card = _card_for_hand(data)
	if _drag_card.is_empty() or _drag_card.get("target") == "self":
		_clear_hover()
		return false
	_set_hover(at_position)
	return _hover


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(at_position, data):
		var target: Dictionary = _target_at(at_position, _drag_card)
		_clear_gesture()
		card_dropped.emit(data, target)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_DRAG_BEGIN, NOTIFICATION_DRAG_END, NOTIFICATION_SCROLL_BEGIN,
		NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_clear_gesture()


func _set_hover(at: Vector2) -> void:
	_aim = at
	_hover = Rect2(Vector2.ZERO, size).has_point(at)
	queue_redraw()


func _clear_hover() -> void:
	_hover = false
	_drag_card = {}
	queue_redraw()


func _clear_gesture() -> void:
	_pointer.reset()
	_clear_hover()


func _draw_venue() -> void:
	Paint.venue(_venue,self)


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	Paint.flames(self)
	preview_message = ""
	if _state.is_empty():
		return
	Effects.traps(self, _state.get("traps", []))
	var active_card: Dictionary = _drag_card if not _drag_card.is_empty() else _card
	if _state.get("status") == "finished" or _state.get("pendingDeliberation") != null:
		active_card = {}
	var mode: String = active_card.get("target", "")
	var highlighted: Array = Effects.preview(self, _engine, active_card, _hover, _aim, _supported_id)
	var effects: Array = _state.get("effects", [])
	for effect: Dictionary in effects:
		Effects.area_effect(self, effect)
	for fighter: Dictionary in fighters:
		Paint.fighter_ground(self, fighter, _selected_id, _supported_id)
		if highlighted.has(fighter.id) or (mode == "fighter" and fighter.hp > 0):
			var tint: Color = Paint.color(active_card.get("color"), Color("#dfc283"))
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
	_labels.paint(self, _supported_id)
	for effect: Dictionary in effects:
		Effects.floating_effect(self, effect)
	if not preview_message.is_empty():
		if _pointer.finger != -1 and _hover:
			preview_message += "\n長按後放開或滑動可取消。"
		Paint.preview_text(self, preview_message, _aim, _hover)
	elif _state.get("status") == "ready":
		Paint.caption(self, Vector2(center.x, size.y - 12.0), "七位鬥士已就位 · 選擇你的贏家",
			Color("#c9bd9c"), 11)
