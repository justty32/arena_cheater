extends RefCounted

const Catalog = preload("res://src/sim/arena/catalog.gd")
const DEFAULT_PATH = "res://data/arena-balance.json"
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

static func load_balance(table) -> Dictionary:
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
