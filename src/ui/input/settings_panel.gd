extends Window

signal ui_scale_requested(value: float)
signal layout_reset_requested

const InputConfig = preload("res://src/ui/input/input_config.gd")
const Widgets = preload("res://src/ui/shared/widgets.gd")
const OPTION_LABELS := {
	"invert_wheel": "反轉滾輪縮放",
	"zoom_step": "縮放倍率",
	"drag_threshold": "拖曳門檻（像素）",
	"snap_enabled": "瞄準吸附",
	"snap_distance": "吸附距離（像素）",
}

var _config: InputConfig
var _binding_buttons: Dictionary = {}
var _option_controls: Dictionary = {}
var _previous_focus: WeakRef
var _close_button: Button
var _swap_button: Button
var _cancel_button: Button
var _prompt: Label
var _save_status: Label
var _retry_button: Button
var _layout_scale: SpinBox
var _layout_scale_value := 1.0
var _action := ""
var _candidate: InputEvent


func _init() -> void:
	visible = false
	title = "競技場設定"
	transient = true
	exclusive = true
	process_mode = Node.PROCESS_MODE_ALWAYS


func configure(config: InputConfig) -> void:
	if _config != null:
		_config.changed.disconnect(_refresh)
		_config.save_failed.disconnect(_show_save_error)
	_config = config
	_config.changed.connect(_refresh)
	_config.save_failed.connect(_show_save_error)
	if is_node_ready():
		_clear_capture()
		_save_status.text = ""
		_retry_button.hide()
		_refresh()


func show_settings() -> void:
	if visible or not is_node_ready() or _config == null:
		return
	var focus_owner := get_parent().get_viewport().gui_get_focus_owner()
	_previous_focus = weakref(focus_owner) if focus_owner != null else null
	popup_centered_clamped(Vector2i(480, 590), 0.9)
	_close_button.grab_focus()


func set_layout_scale(value: float) -> void:
	_layout_scale_value = clampf(value, 0.75, 2.0)
	if _layout_scale != null:
		_layout_scale.set_value_no_signal(_layout_scale_value * 100.0)


func _ready() -> void:
	theme = Widgets.theme()
	var frame := PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body := VBoxContainer.new()
	frame.add_child(body)

	var toolbar := HBoxContainer.new()
	body.add_child(toolbar)
	Widgets.button(toolbar, "RestoreInput", "還原全部輸入", _reset_input)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(spacer)
	_close_button = Widgets.button(toolbar, "Close", "關閉", hide)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(tabs)
	var bindings := _add_tab(tabs, "快捷鍵")
	for action in InputConfig.ACTION_LABELS:
		var row := _add_row(bindings, InputConfig.ACTION_LABELS[action])
		_binding_buttons[action] = Widgets.button(row, action, "", _start_capture.bind(action))
		Widgets.button(row, "Restore", "還原", _restore_binding.bind(action))

	var pointer := _add_tab(tabs, "滑鼠與瞄準")
	for key in OPTION_LABELS:
		var row := _add_row(pointer, OPTION_LABELS[key])
		if InputConfig.OPTION_RANGES.has(key):
			var limits: Vector3 = InputConfig.OPTION_RANGES[key]
			var spin := _add_spin(row, limits.x, limits.y, limits.z)
			spin.value_changed.connect(_set_option.bind(key))
			_option_controls[key] = spin
		else:
			var toggle := CheckBox.new()
			row.add_child(toggle)
			toggle.toggled.connect(_set_option.bind(key))
			_option_controls[key] = toggle
		Widgets.button(row, "Restore", "還原", _restore_option.bind(key))

	var layout := _add_tab(tabs, "布局")
	var scale_row := _add_row(layout, "UI 比例（%）")
	_layout_scale = _add_spin(scale_row, 75.0, 200.0, 1.0)
	_layout_scale.set_value_no_signal(_layout_scale_value * 100.0)
	_layout_scale.value_changed.connect(_request_layout_scale)
	Widgets.button(scale_row, "Restore", "還原", func(): _layout_scale.value = 100.0)
	Widgets.button(layout, "ResetLayout", "還原全部布局", func(): layout_reset_requested.emit())

	var capture_row := HBoxContainer.new()
	body.add_child(capture_row)
	_prompt = Widgets.label(capture_row, "CapturePrompt")
	_swap_button = Widgets.button(capture_row, "Swap", "交換", _swap_binding)
	_cancel_button = Widgets.button(capture_row, "Cancel", "取消", _clear_capture)
	_clear_capture()
	tabs.tab_changed.connect(func(_index: int): _clear_capture())

	var save_row := HBoxContainer.new()
	body.add_child(save_row)
	_save_status = Widgets.label(save_row, "SaveStatus")
	_retry_button = Widgets.button(save_row, "RetrySave", "重新保存", _save)
	_retry_button.hide()
	close_requested.connect(hide)
	visibility_changed.connect(_on_visibility_changed)
	_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			if _action.is_empty():
				get_viewport().set_input_as_handled()
				hide()
				return
			if _candidate != null:
				get_viewport().set_input_as_handled()
				_clear_capture()
				return
	if _action.is_empty() or _candidate != null:
		return
	if event is InputEventMouseButton:
		if _cancel_button.get_global_rect().has_point(event.position) \
				or _close_button.get_global_rect().has_point(event.position):
			return
	elif not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo():
		_try_binding(event)


func _unhandled_input(_event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()


func _add_tab(tabs: TabContainer, caption: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = caption
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return content


func _add_row(parent: Control, caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	Widgets.label(row, "Label", caption)
	return row


func _add_spin(parent: Control, minimum: float, maximum: float, increment: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = increment
	parent.add_child(spin)
	return spin


func _refresh() -> void:
	if _config == null or _binding_buttons.is_empty():
		return
	for action in _binding_buttons:
		_binding_buttons[action].text = _config.binding_label(action)
	for key in _option_controls:
		var control: Control = _option_controls[key]
		if control is SpinBox:
			control.set_value_no_signal(_config.values[key])
		elif control is CheckBox:
			control.set_pressed_no_signal(_config.values[key])


func _start_capture(action: String) -> void:
	_clear_capture()
	_action = action
	_prompt.text = "請按下「%s」要使用的按鍵。" % InputConfig.ACTION_LABELS[action]
	_cancel_button.show()


func _restore_binding(action: String) -> void:
	_start_capture(action)
	_try_binding(_config.default_binding_event(action))


func _try_binding(event: InputEvent) -> void:
	if not _config.accepts_binding(_action, event):
		match _action:
			"pan":
				_prompt.text = "平移需要可按住的滑鼠按鍵。"
			"select":
				_prompt.text = "選取需要可按住的鍵盤或滑鼠按鍵。"
			_:
				_prompt.text = "請使用鍵盤或滑鼠按鍵。"
		return
	if _config.rebind(_action, event):
		_clear_capture()
		_save()
		return

	_candidate = event
	var names := PackedStringArray()
	for action in _config.conflicting_actions(_action, event):
		names.append(InputConfig.ACTION_LABELS[action])
	var can_exchange := _config.can_swap(_action, event)
	_prompt.text = "此按鍵已用於「%s」。" % "、".join(names)
	if not can_exchange:
		_prompt.text += "這組綁定無法交換。"
	_swap_button.visible = can_exchange
	_cancel_button.grab_focus()


func _swap_binding() -> void:
	if _config.rebind(_action, _candidate, true):
		_clear_capture()
		_save()


func _clear_capture() -> void:
	var button := _binding_buttons.get(_action) as Button
	_action = ""
	_candidate = null
	_prompt.text = ""
	_swap_button.hide()
	_cancel_button.hide()
	if button != null and visible and button.is_visible_in_tree():
		button.grab_focus()


func _reset_input() -> void:
	_clear_capture()
	_config.reset_defaults()
	_save()


func _set_option(value: Variant, key: String) -> void:
	_config.set_option(key, value)
	_save()


func _restore_option(key: String) -> void:
	_set_option(InputConfig.DEFAULT_VALUES[key], key)


func _request_layout_scale(percent: float) -> void:
	_layout_scale_value = percent / 100.0
	ui_scale_requested.emit(_layout_scale_value)


func _save() -> void:
	_save_status.text = ""
	_retry_button.hide()
	_config.save()


func _show_save_error(message: String) -> void:
	_save_status.text = message
	_retry_button.show()


func _on_visibility_changed() -> void:
	if visible:
		return
	_clear_capture()
	if _previous_focus != null:
		var focus_owner := _previous_focus.get_ref() as Control
		_previous_focus = null
		if is_instance_valid(focus_owner) and focus_owner.is_visible_in_tree():
			focus_owner.grab_focus()


func _exit_tree() -> void:
	_previous_focus = null
	if _prompt != null:
		_clear_capture()
