extends RefCounted

signal changed
signal save_failed(message: String)

const VERSION := 1
const SETTINGS_PATH := "user://arena-input.json"
const ACTION_LABELS := {
	"slot_1": "手牌第 1 格", "slot_2": "手牌第 2 格",
	"slot_3": "手牌第 3 格", "slot_4": "手牌第 4 格",
	"page_prev": "上一頁", "page_next": "下一頁",
	"select": "選取", "pan": "平移", "confirm": "確認施放", "cancel": "取消",
	"zoom_in": "放大", "zoom_out": "縮小", "camera_reset": "重設視角",
	"layout_edit": "編輯布局", "pause": "暫停",
	"speed_025": "0.25 倍速", "speed_05": "0.5 倍速", "speed_1": "1 倍速",
	"speed_2": "2 倍速", "speed_3": "3 倍速",
}
# Positive identifiers are logical keys. Negative identifiers are mouse buttons.
const DEFAULT_BINDINGS := {
	"slot_1": KEY_1, "slot_2": KEY_2, "slot_3": KEY_3, "slot_4": KEY_4,
	"page_prev": KEY_Q, "page_next": KEY_E, "select": -MOUSE_BUTTON_LEFT,
	"pan": -MOUSE_BUTTON_LEFT, "confirm": -MOUSE_BUTTON_RIGHT, "cancel": KEY_ESCAPE,
	"zoom_in": -MOUSE_BUTTON_WHEEL_UP, "zoom_out": -MOUSE_BUTTON_WHEEL_DOWN,
	"camera_reset": KEY_HOME, "layout_edit": KEY_F2, "pause": KEY_SPACE,
	"speed_025": KEY_F5, "speed_05": KEY_F6, "speed_1": KEY_F7,
	"speed_2": KEY_F8, "speed_3": KEY_F9,
}
const DEFAULT_VALUES := {
	"drag_threshold": 6.0, "snap_enabled": true, "snap_distance": 16.0,
	"zoom_step": 1.1, "invert_wheel": false,
}
# Min, max and increment for the settings controls.
const OPTION_RANGES := {
	"drag_threshold": Vector3(0.0, 64.0, 1.0),
	"snap_distance": Vector3(0.0, 128.0, 1.0),
	"zoom_step": Vector3(1.01, 2.0, 0.01),
}
const MOUSE_LABELS := {
	MOUSE_BUTTON_LEFT: "滑鼠左鍵", MOUSE_BUTTON_RIGHT: "滑鼠右鍵",
	MOUSE_BUTTON_MIDDLE: "滑鼠中鍵", MOUSE_BUTTON_WHEEL_UP: "滾輪向上",
	MOUSE_BUTTON_WHEEL_DOWN: "滾輪向下", MOUSE_BUTTON_WHEEL_LEFT: "滾輪向左",
	MOUSE_BUTTON_WHEEL_RIGHT: "滾輪向右", MOUSE_BUTTON_XBUTTON1: "滑鼠側鍵 1",
	MOUSE_BUTTON_XBUTTON2: "滑鼠側鍵 2",
}

var values: Dictionary = DEFAULT_VALUES.duplicate()
var _bindings: Dictionary = DEFAULT_BINDINGS.duplicate()
var _path: String


func _init(path: String = SETTINGS_PATH) -> void:
	_path = path


func matches(action: String, event: InputEvent, pressed: bool = true) -> bool:
	return event != null and not event.is_echo() and event.is_pressed() == pressed \
		and _bindings.has(action) and _bindings[action] == _event_code(event)


func binding_label(action: String) -> String:
	var code: int = _bindings.get(action, 0)
	if code < 0:
		return MOUSE_LABELS[-code]
	return OS.get_keycode_string(code) if code > 0 else ""


func accepts_binding(action: String, event: InputEvent) -> bool:
	return DEFAULT_BINDINGS.has(action) and _supports(action, _event_code(event))


func conflicting_actions(action: String, event: InputEvent) -> Array[String]:
	return _conflicts(action, _event_code(event))


func can_swap(action: String, event: InputEvent) -> bool:
	return not _proposed_bindings(action, _event_code(event), true).is_empty()


func rebind(action: String, event: InputEvent, swap: bool = false) -> bool:
	return _apply_bindings(_proposed_bindings(action, _event_code(event), swap))


func restore_binding(action: String, swap: bool = false) -> bool:
	if not DEFAULT_BINDINGS.has(action):
		return false
	return _apply_bindings(_proposed_bindings(action, DEFAULT_BINDINGS[action], swap))


func default_binding_event(action: String) -> InputEvent:
	var code: int = DEFAULT_BINDINGS.get(action, 0)
	if code < 0:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = -code
		return mouse
	var key := InputEventKey.new()
	key.keycode = code
	return key


func set_option(key: String, value: Variant) -> void:
	if not _valid_option(key, value) or values.get(key) == value:
		return
	values[key] = float(value) if OPTION_RANGES.has(key) else value
	changed.emit()


func reset_defaults() -> void:
	_bindings = DEFAULT_BINDINGS.duplicate()
	values = DEFAULT_VALUES.duplicate()
	changed.emit()


func save() -> bool:
	var temporary_path := _path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return _save_error(FileAccess.get_open_error())
	file.store_string(JSON.stringify({
		"version": VERSION, "bindings": _bindings, "values": values,
	}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, _path)
	if error != OK:
		return _save_error(error)
	return true


func load_settings() -> void:
	var bindings: Dictionary = DEFAULT_BINDINGS.duplicate()
	var options: Dictionary = DEFAULT_VALUES.duplicate()
	if FileAccess.file_exists(_path):
		var parser := JSON.new()
		var parse_error := parser.parse(FileAccess.get_file_as_string(_path))
		var data: Variant = parser.data if parse_error == OK else null
		if data is Dictionary and _is_current_version(data.get("version")):
			bindings = _load_bindings(data.get("bindings"))
			var stored_values: Variant = data.get("values")
			if stored_values is Dictionary:
				for key in DEFAULT_VALUES:
					var value: Variant = stored_values.get(key)
					if _valid_option(key, value):
						options[key] = float(value) if OPTION_RANGES.has(key) else value
	_bindings = bindings
	values = options
	changed.emit()


func _event_code(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	if event is InputEventMouseButton:
		return -event.button_index
	return 0


func _supports(action: String, code: int) -> bool:
	if action == "pan":
		return code in [-MOUSE_BUTTON_LEFT, -MOUSE_BUTTON_RIGHT, -MOUSE_BUTTON_MIDDLE,
			-MOUSE_BUTTON_XBUTTON1, -MOUSE_BUTTON_XBUTTON2]
	if action == "select" and code in [-MOUSE_BUTTON_WHEEL_UP, -MOUSE_BUTTON_WHEEL_DOWN,
			-MOUSE_BUTTON_WHEEL_LEFT, -MOUSE_BUTTON_WHEEL_RIGHT]:
		return false
	return MOUSE_LABELS.has(-code) if code < 0 else code > 0 and not OS.get_keycode_string(code).is_empty()


func _can_share(first: String, second: String) -> bool:
	return (first == "select" and second == "pan") or (first == "pan" and second == "select")


func _conflicts(action: String, code: int) -> Array[String]:
	var result: Array[String] = []
	for other in _bindings:
		if other != action and _bindings[other] == code and not _can_share(action, other):
			result.append(other)
	return result


func _proposed_bindings(action: String, code: int, swap: bool) -> Dictionary:
	if not DEFAULT_BINDINGS.has(action) or not _supports(action, code):
		return {}
	var conflicts := _conflicts(action, code)
	if not swap and not conflicts.is_empty():
		return {}
	var proposed := _bindings.duplicate()
	proposed[action] = code
	for other in conflicts:
		proposed[other] = _bindings[action]
	return proposed if _valid_bindings(proposed) else {}


func _apply_bindings(proposed: Dictionary) -> bool:
	if proposed.is_empty():
		return false
	if proposed != _bindings:
		_bindings = proposed
		changed.emit()
	return true


func _valid_bindings(bindings: Dictionary) -> bool:
	var owners := {}
	for action in bindings:
		var code: int = bindings[action]
		if not _supports(action, code):
			return false
		if owners.has(code) and not _can_share(action, owners[code]):
			return false
		owners[code] = action
	return true


func _load_bindings(stored: Variant) -> Dictionary:
	var bindings: Dictionary = DEFAULT_BINDINGS.duplicate()
	if stored is Dictionary:
		for action in DEFAULT_BINDINGS:
			var value: Variant = stored.get(action)
			if (value is int or value is float) and is_finite(float(value)) \
					and absf(float(value)) <= KEY_UNKNOWN and float(value) == floorf(float(value)):
				var code := int(value)
				if _supports(action, code):
					bindings[action] = code
	if not _valid_bindings(bindings):
		return DEFAULT_BINDINGS.duplicate()
	return bindings


func _valid_option(key: String, value: Variant) -> bool:
	if not DEFAULT_VALUES.has(key):
		return false
	if not OPTION_RANGES.has(key):
		return value is bool
	if not (value is float or value is int):
		return false
	var limits: Vector3 = OPTION_RANGES[key]
	return is_finite(float(value)) and float(value) >= snappedf(limits.x, 0.01) \
		and float(value) <= snappedf(limits.y, 0.01)


func _is_current_version(version: Variant) -> bool:
	return (version is int or version is float) and version == VERSION


func _save_error(error: Error) -> bool:
	save_failed.emit("設定尚未保存（%s）" % error_string(error))
	return false
