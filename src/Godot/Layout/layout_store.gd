extends RefCounted
## Versioned relative rectangles. Unknown modules and invalid fields use defaults.

const VERSION = 1
const MIN_SCALE = 0.75
const MAX_SCALE = 2.0

const DEFAULTS = {
	"bottom": [Rect2(0.02, 0.58, 0.67, 0.40), "", 0],
	"side": [Rect2(0.70, 0.02, 0.28, 0.75), "", 1],
	"cards": [Rect2(0.02, 0.52, 0.32, 0.35), "bottom", 0],
	"payment": [Rect2(0.35, 0.52, 0.17, 0.31), "bottom", 1],
	"effect": [Rect2(0.53, 0.52, 0.18, 0.31), "bottom", 2],
	"exchange": [Rect2(0.72, 0.52, 0.16, 0.31), "bottom", 3],
	"roster": [Rect2(0.69, 0.02, 0.25, 0.17), "side", 0],
	"inspector": [Rect2(0.69, 0.20, 0.25, 0.23), "side", 1],
	"support": [Rect2(0.69, 0.44, 0.25, 0.14), "side", 2],
	"log": [Rect2(0.69, 0.59, 0.25, 0.21), "side", 3],
	"opponents": [Rect2(0.69, 0.43, 0.25, 0.30), "side", 4],
}


static func default_item(id: String) -> Dictionary:
	var defaults: Array = DEFAULTS[id]
	return {
		"rect": defaults[0], "parent": defaults[1], "order": defaults[2],
		"scale": 1.0, "collapsed": false,
	}


static func read(path: String) -> Dictionary:
	var data := _read_json(path)
	var raw_items = data.get("items")
	var saved_items: Dictionary = raw_items if raw_items is Dictionary else {}
	var items := {}
	for id: String in DEFAULTS:
		var item := default_item(id)
		var raw_item = saved_items.get(id)
		if not raw_item is Dictionary:
			items[id] = item
			continue
		item.rect = _decode_rect(raw_item.get("rect"), item.rect)
		var parent = raw_item.get("parent")
		if parent is String and parent in ["", item.parent]:
			item.parent = parent
		var order = raw_item.get("order")
		if _finite_number(order) and float(order) == floorf(float(order)):
			item.order = int(clampf(float(order), 0, DEFAULTS.size() - 1))
		item.scale = valid_scale(raw_item.get("scale"))
		var collapsed = raw_item.get("collapsed")
		if collapsed is bool:
			item.collapsed = collapsed
		items[id] = item
	return {"items": items, "scale": valid_scale(data.get("scale"))}


static func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	var version = data.get("version")
	return data if _finite_number(version) and float(version) == VERSION else {}


static func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


static func _decode_rect(value: Variant, fallback: Rect2) -> Rect2:
	if not value is Array or value.size() != 4:
		return fallback
	for coordinate in value:
		if not _finite_number(coordinate):
			return fallback
	if value[2] <= 0.0 or value[3] <= 0.0:
		return fallback
	return Rect2(clampf(value[0], 0.0, 1.0), clampf(value[1], 0.0, 1.0),
		clampf(value[2], 0.01, 1.0), clampf(value[3], 0.01, 1.0))


static func valid_scale(value: Variant) -> float:
	if _finite_number(value):
		return clampf(float(value), MIN_SCALE, MAX_SCALE)
	return 1.0


static func write(path: String, items: Dictionary, ui_scale: float) -> Error:
	var encoded := {}
	for id: String in items:
		var item: Dictionary = items[id].duplicate()
		var rect: Rect2 = item.rect
		item.rect = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
		encoded[id] = item
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": VERSION, "scale": ui_scale, "items": encoded},
		"", true, true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, path)
