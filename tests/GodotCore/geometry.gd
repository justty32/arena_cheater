extends RefCounted

const Field = preload("res://src/ui/arena/field/arena_field.gd")
const Labels = preload("res://src/ui/arena/field/field_labels.gd")
var engine
var test

class LabelField:
	var size: Vector2 = Vector2(500, 400)
	var sim_time: float = 0.0
	var fighters: Array = []
	var boxes: Array[Rect2] = []
	var body: Rect2 = Rect2(190, 206, 40, 44)
	func get_theme_default_font() -> Font:
		return ThemeDB.fallback_font
	func body_rect(_fighter: Dictionary) -> Rect2:
		return body
	func actor_scale(_fighter: Dictionary) -> float:
		return 1.0
	func draw_line(_from, _to, _color, _width, _antialiased) -> void:
		pass
	func draw_rect(rect: Rect2, color: Color) -> void:
		if color == Color("#191921eb"):
			boxes.append(rect)
	func draw_string(_font, _baseline, _label, _align, _width, _size, _color) -> void:
		pass

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [projection_round_trip, crowded_labels_resize, stable_labels_pause_and_reset]

func projection_round_trip() -> bool:
	var field = Field.new()
	field.radius = engine.arena_radius
	for bounds in [Vector2(1200, 700), Vector2(390, 440)]:
		field.size = bounds
		field._update_projection()
		for point in [Vector2.ZERO, Vector2(4, -3), Vector2(-7, 1)]:
			var result: Vector2 = field.world_point(field.project(point))
			test.check(point.distance_to(result) <= 0.00001, "projection round trip %s/%s" % [bounds, point])
		var edge = {"x": 0.0, "y": engine.arena_radius}
		test.check(engine.is_area_spell_target(engine.cards["lightning-rain"], edge), "circle edge in world space")
		test.check(not engine.is_area_spell_target(engine.cards["lightning-rain"], {"x": 6.0, "y": 6.0}), "diagonal outside world circle")
	field.free()
	return true

func _fake_field(count: int) -> LabelField:
	var field = LabelField.new()
	for index in range(count):
		field.fighters.append({"id": str(index), "name": "Fighter%s" % index, "hp": 100.0,
			"maxHp": 100.0, "stamina": 10.0, "maxStamina": 10.0})
	return field

func _paint(labels, field: LabelField, supporter: String = "") -> Array:
	field.boxes.clear()
	labels.paint(field, supporter)
	return field.boxes.duplicate()

func crowded_labels_resize() -> bool:
	var field = _fake_field(7)
	var labels = Labels.new()
	var initial: Array = field.fighters.duplicate(true)
	var boxes: Array = _paint(labels, field)
	test.equal(boxes.size(), 7, "all crowded labels drawn")
	for index in range(boxes.size()):
		var box: Rect2 = boxes[index]
		test.check(Rect2(Vector2.ZERO, field.size).encloses(box), "label contained")
		test.check(not box.intersects(field.body), "label avoids fighter body")
		for later in boxes.slice(index + 1):
			test.check(not box.intersects(later), "crowded labels avoid overlap")
	field.size = Vector2(180, 160)
	boxes = _paint(labels, field)
	test.equal(boxes.size(), 7, "all resized labels drawn")
	for box in boxes:
		test.check(Rect2(Vector2.ZERO, field.size).encloses(box), "resized label contained")
	test.equal(field.fighters, initial, "layout leaves actor data untouched")
	return true

func stable_labels_pause_and_reset() -> bool:
	var field = _fake_field(2)
	var labels = Labels.new()
	field.sim_time = 1.0
	var crowded: Array = _paint(labels, field)
	field.fighters.reverse()
	test.equal(_paint(Labels.new(), field), crowded, "ordering independent")
	test.equal(_paint(labels, field), crowded, "reordered redraw stable")
	field.fighters.pop_back()
	var retained: Array = _paint(labels, field)
	test.equal(retained[0], crowded[1], "temporarily keeps prior offset")
	for index in range(5):
		test.equal(_paint(labels, field), retained, "unchanged game time keeps offset")
	field.sim_time = 2.0
	var home: Array = _paint(Labels.new(), field)
	test.equal(_paint(labels, field), home, "returns home after game time advances")
	field = _fake_field(2)
	_paint(labels, field)
	field.fighters.pop_front()
	labels.reset()
	test.equal(_paint(labels, field), _paint(Labels.new(), field), "reset discards old fighter offsets")
	return true
