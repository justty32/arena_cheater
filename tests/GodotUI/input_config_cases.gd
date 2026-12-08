extends SceneTree

const InputConfig = preload("res://src/Godot/Input/input_config.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_test_bindings()
	_test_options()
	_test_persistence()
	print("Input config: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_bindings() -> void:
	var config := InputConfig.new()
	var left := _mouse(MOUSE_BUTTON_LEFT)
	_check(config.matches("select", left) and config.matches("pan", left), "default tap/drag share left button")
	_check(not config.rebind("confirm", left), "confirm cannot silently share pan")
	_check(not config.rebind("pan", _key(KEY_G), true), "pan requires a mouse button")
	_check(not config.rebind("pan", _mouse(MOUSE_BUTTON_WHEEL_UP), true), "pan requires a holdable button")
	_check(not config.rebind("select", _mouse(MOUSE_BUTTON_WHEEL_UP), true), "select requires a release event")
	_check(not config.rebind("missing", _key(KEY_G)), "unknown action is rejected")
	_check(not config.matches("missing", _key(KEY_G)), "unknown action cannot match")

	var old_label := config.binding_label("slot_1")
	_check(not config.rebind("slot_1", _key(KEY_2)), "cancel leaves a conflicting binding unchanged")
	_check(config.binding_label("slot_1") == old_label, "rejected rebind keeps the label")
	_check(config.rebind("slot_1", _key(KEY_2), true), "swap succeeds")
	_check(config.matches("slot_2", _key(KEY_1)), "swap moves old binding to the displaced action")
	_check(config.matches("slot_1", _key(KEY_2)), "new binding matches")
	_check(not config.matches("slot_1", _key(KEY_1)), "old binding stops matching")
	_check(config.binding_label("slot_1") != old_label, "label follows new binding")
	_check(not config.matches("slot_1", _key(KEY_2, true, true)), "key echo does not match")
	_check(not config.matches("slot_1", _key(KEY_2, false)), "release does not match press")
	_check(config.matches("slot_1", _key(KEY_2, false), false), "release matches explicit release request")
	_check(config.restore_binding("slot_1", true), "per-action restore supports swap")
	_check(config.binding_label("slot_1") == old_label, "per-action restore refreshes label")

	_check(not config.rebind("slot_3", left, true), "swap rejects an invalid displaced pan binding")
	_check(config.matches("slot_3", _key(KEY_3)) and config.matches("pan", left), "invalid swap is atomic")
	_check(config.rebind("zoom_in", _key(KEY_Z)), "zoom accepts a keyboard binding")
	_check(not config.matches("zoom_in", _mouse(MOUSE_BUTTON_WHEEL_UP)), "old zoom wheel binding stops matching")
	_check(config.matches("zoom_in", _key(KEY_Z)), "new zoom key matches")
	_check(config.matches("zoom_out", _mouse(MOUSE_BUTTON_WHEEL_DOWN)), "zoom out remains independently bound")


func _test_options() -> void:
	var config := InputConfig.new()
	var notifications := []
	config.changed.connect(func(): notifications.append(true))
	config.set_option("drag_threshold", 12)
	config.set_option("snap_enabled", false)
	config.set_option("snap_distance", -1)
	config.set_option("zoom_step", INF)
	config.set_option("invert_wheel", "yes")
	config.set_option("unknown", true)
	_check(config.values.drag_threshold == 12.0 and not config.values.snap_enabled, "supported options update")
	_check(config.values.snap_distance == 16.0 and config.values.zoom_step == 1.1, "invalid numbers retain defaults")
	_check(not config.values.invert_wheel and not config.values.has("unknown"), "invalid flags and unknown options are ignored")
	_check(notifications.size() == 2, "only effective changes emit a notification")
	config.reset_defaults()
	_check(config.values == InputConfig.DEFAULT_VALUES and notifications.size() == 3, "reset restores the options and notifies")


func _test_persistence() -> void:
	var path := "user://input-config-test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var config := InputConfig.new(path)
	config.rebind("zoom_in", _key(KEY_Z))
	config.set_option("snap_distance", 22)
	_check(config.save(), "settings save")
	config.set_option("snap_distance", 24)
	_check(config.save(), "saving can replace the previous settings")
	var restored := InputConfig.new(path)
	restored.load_settings()
	_check(restored.values.snap_distance == 24.0 and restored.matches("zoom_in", _key(KEY_Z)), "latest settings reload")

	_write_fixture(path, '{"version":1,"bindings":{"pan":65,"unknown":66},"values":{"snap_distance":19,"invert_wheel":2,"unknown":true}}')
	restored.load_settings()
	_check(restored.values.snap_distance == 19.0 and not restored.values.invert_wheel, "valid options survive invalid fields")
	_check(not restored.values.has("unknown") and restored.matches("pan", _mouse(MOUSE_BUTTON_LEFT)), "unknown fields and invalid pan fall back")

	_write_fixture(path, '{"version":1,"bindings":{"confirm":-1},"values":{}}')
	restored.load_settings()
	_check(restored.matches("confirm", _mouse(MOUSE_BUTTON_RIGHT)), "stored binding conflicts fall back safely")

	_write_fixture(path, '{"version":99,"bindings":{"zoom_in":90},"values":{"snap_distance":44}}')
	restored.load_settings()
	_check(restored.values == InputConfig.DEFAULT_VALUES and restored.matches("zoom_in", _mouse(MOUSE_BUTTON_WHEEL_UP)), "unknown version falls back")

	restored.set_option("snap_distance", 33)
	_write_fixture(path, "{broken")
	restored.load_settings()
	_check(restored.values == InputConfig.DEFAULT_VALUES, "corrupt JSON resets previously loaded options")
	DirAccess.remove_absolute(path)

	var unwritable := InputConfig.new(path.path_join("missing/settings.json"))
	var messages: Array[String] = []
	unwritable.save_failed.connect(func(message: String): messages.append(message))
	_check(not unwritable.save() and messages.size() == 1, "save failure emits a message")


func _write_fixture(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "fixture can be opened")
	if file != null:
		file.store_string(contents)
		file.close()


func _key(code: Key, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: ", description)
