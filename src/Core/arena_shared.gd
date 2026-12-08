extends RefCounted

const Catalog = preload("res://src/Core/arena_catalog.gd")
const DEFAULT_PATH = "res://src/arena/data/arena-balance.json"
const COLORS = ["yellow", "blue", "green", "black", "red"]
const DUNG_TICK_EPSILON = 1e-9
const JS_EPSILON = 2.220446049250313e-16
var balance: Dictionary
var cards: Dictionary
var arena_radius: float
var spike_pit_radius: float
var throw_target_radius: float
var throw_origin: Dictionary
var throw_profiles: Dictionary
var redraw_cooldown: float

func _init(source: String = DEFAULT_PATH) -> void:
	var content = source.strip_edges()
	if not content.begins_with("{") and not content.begins_with("["):
		if not FileAccess.file_exists(source):
			push_error("Missing arena balance file: " + source)
			return
		content = FileAccess.get_file_as_string(source)
	balance = load_balance(JSON.parse_string(content))
	if balance.is_empty():
		push_error("Invalid arena balance table")
		return
	cards = Catalog.build_cards(balance)
	arena_radius = balance.arenaRadius
	spike_pit_radius = balance.trapRadius
	throw_target_radius = arena_radius - balance.throwInset
	throw_origin = {"x": 0.0, "y": arena_radius}
	redraw_cooldown = balance.redrawCooldown
	for kind in ["sword", "spear", "hatchet", "club", "bow", "shield", "stone", "pot", "dung"]:
		var prefix: String = "throw" + kind.capitalize()
		throw_profiles[kind] = {"damage": balance[prefix + "Damage"], "disposable": balance[prefix + "Disposable"], "bypassDefense": balance[prefix + "BypassDefense"]}

func load_balance(table) -> Dictionary:
	if not table is Dictionary or table.get("contract") != "wf-table/1" or table.get("schema_version") != 2:
		return {}
	if table.get("columns") != ["id", "value", "unit"] or table.get("link_columns") != [] or not table.get("rows") is Array:
		return {}
	var result: Dictionary = {}
	for row in table.rows:
		if not row is Dictionary or row.size() != 3 or not row.has_all(["id", "unit", "value"]) or not Catalog.SCHEMA.has(row.id):
			return {}
		var spec: Array = Catalog.SCHEMA[row.id]
		if result.has(spec[0]) or row.unit != spec[1]:
			return {}
		var value = row.value
		if spec[2] == "boolean":
			if typeof(value) != TYPE_BOOL:
				return {}
		else:
			if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(value):
				return {}
			if row.unit == "count" and floor(value) != value:
				return {}
			if (row.unit == "scalar" and absf(value) > 1) or (row.unit != "scalar" and value < 0):
				return {}
			if row.unit in ["s", "m/s", "rad/s", "ratio"] and value == 0:
				return {}
			if row.unit == "count":
				value = int(value)
		result[spec[0]] = value
	return result if result.size() == Catalog.SCHEMA.size() else {}

func next_uint(value: int) -> int:
	return (value * 1664525 + 1013904223) & 0xffffffff

func random(state: Dictionary) -> float:
	state.randomState = next_uint(state.randomState)
	return state.randomState / 4294967296.0

func draw_stones(state: Dictionary, count: int) -> void:
	for i in range(count):
		state.stones.append({"id": state.nextId, "color": COLORS[floori(random(state) * COLORS.size())]})
		state.nextId += 1

func distance(a: Dictionary, b: Dictionary) -> float:
	return hypot2(a.x - b.x, a.y - b.y)

# Scale first, as in JavaScript Math.hypot. The order matters for near-tied targets.
func hypot2(dx: float, dy: float) -> float:
	var largest = maxf(absf(dx), absf(dy))
	if largest == 0.0 or is_inf(largest):
		return largest
	var smaller = minf(absf(dx), absf(dy)) / largest
	return sqrt(1.0 + smaller * smaller) * largest

func _within(point: Dictionary, radius: float) -> bool:
	return point.has_all(["x", "y"]) and is_finite(point.x) and is_finite(point.y) and distance(point, {"x": 0, "y": 0}) <= radius

func is_throwable_target(card: Dictionary, point: Dictionary) -> bool:
	return card.target == "ground" and _within(point, throw_target_radius) and (not card.has("throwRange") or distance(point, throw_origin) <= card.throwRange)

func is_trap_target(card: Dictionary, point: Dictionary) -> bool:
	return card.target == "trap" and _within(point, throw_target_radius)

func is_area_spell_target(card: Dictionary, point: Dictionary) -> bool:
	return card.target == "area" and _within(point, arena_radius)

func area_spell_targets(fighters: Array, card: Dictionary, point: Dictionary) -> Array:
	if not is_area_spell_target(card, point):
		return []
	return fighters.filter(func(f): return f.hp > 0 and distance(f, point) <= card.areaRadius)

func has_pending_dung_tick(fighter: Dictionary) -> bool:
	var damage = fighter.get("dungDamage")
	return fighter.hp > 0 and damage != null and damage.nextTickAt <= damage.until + DUNG_TICK_EPSILON

func has_pending_dung_damage(state: Dictionary) -> bool:
	return state.fighters.any(has_pending_dung_tick)

func is_resolving_arena(state: Dictionary) -> bool:
	return state.time >= balance.matchDuration or state.fighters.filter(func(f): return f.hp > 0).size() <= 1

func swept_circle_time(a0: Dictionary, a1: Dictionary, b0: Dictionary, b1: Dictionary, radius: float):
	var x: float = a0.x - b0.x
	var y: float = a0.y - b0.y
	var vx: float = a1.x - a0.x - (b1.x - b0.x)
	var vy: float = a1.y - a0.y - (b1.y - b0.y)
	var c = x * x + y * y - radius * radius
	if c <= 0:
		return 0.0
	var a = vx * vx + vy * vy
	if a < 1e-12:
		return null
	var b = 2 * (x * vx + y * vy)
	var discriminant = b * b - 4 * a * c
	if discriminant < 0:
		return null
	var t = (-b - sqrt(discriminant)) / (2 * a)
	return clampf(t, 0, 1) if t >= -1e-9 and t <= 1 + 1e-9 else null

func hundredths(value: float) -> float:
	var scaled = (value + JS_EPSILON) * 100
	var lower = floorf(scaled)
	return (lower + (1 if scaled - lower >= 0.5 else 0)) / 100.0

func format_hp(value: float) -> String:
	var result = "%.2f" % maxf(0, hundredths(value))
	return result.trim_suffix("0").trim_suffix("0").trim_suffix(".")
