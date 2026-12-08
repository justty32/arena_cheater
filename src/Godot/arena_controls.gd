extends RefCounted
## Routes global arena actions after GUI controls have had first refusal.
const UI = preload("res://src/Godot/widgets.gd")
var view
var config
var settings
var edit_button: Button
var reset_button: Button

func setup(owner_view, commands: Control) -> void:
	view = owner_view
	config = preload("res://src/Godot/Input/input_config.gd").new()
	config.load_settings()
	view.field.input_config = config
	view.hand.input_config = config
	settings = preload("res://src/Godot/Input/settings_panel.gd").new()
	view.add_child(settings)
	settings.configure(config)
	settings.visibility_changed.connect(_settings_changed)
	UI.button(commands,"InputSettings","操作設定",open_settings)
	edit_button = UI.button(commands,"EditLayout","調整布局",toggle_layout)
	reset_button = UI.button(commands,"ResetCamera","全場視角",view.field.reset_camera)
	UI.button(commands,"ResetLayout","還原布局",func(): view.layout_host.reset_layout())
	config.changed.connect(_bindings_changed)
	config.save_failed.connect(_save_failed)
	_bindings_changed()

func _save_failed(message: String) -> void:
	view.feedback.text = message

func release() -> void:
	# Config and this router are RefCounted; remove their signal cycle on unmount.
	if config != null:
		config.changed.disconnect(_bindings_changed)
		config.save_failed.disconnect(_save_failed)
	config = null
	settings = null
	view = null

func blocked() -> bool:
	return view.pregame_open() or settings.visible or (view.layout_host != null and view.layout_host.is_editing())

func _text_focused() -> bool:
	var focus = view.get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit or focus is SpinBox

func open_settings() -> void:
	if view.pregame_open():
		return
	view.field.clear_interaction()
	settings.show_settings()
	view.refresh()

func _settings_changed() -> void:
	view.field.clear_interaction()
	view.refresh()

func _bindings_changed() -> void:
	view.hand.refresh(true)
	edit_button.text = "調整布局 [%s]" % config.binding_label("layout_edit")
	reset_button.text = "全場視角 [%s]" % config.binding_label("camera_reset")
	view.field.clear_interaction()

func toggle_layout() -> void:
	if view.layout_host:
		view.layout_host.toggle_editing()

func on_layout_editing(enabled: bool) -> void:
	view.field.clear_interaction()
	edit_button.text = "完成布局" if enabled else "調整布局 [%s]" % config.binding_label("layout_edit")
	view.refresh()

func capture(event: InputEvent) -> void:
	if view.pregame_open() or settings.visible or _text_focused():
		return
	if config.matches("cancel",event) and view.get_viewport().gui_is_dragging():
		view.get_viewport().gui_cancel_drag()
		view.hand.cancel()
		view.field.clear_interaction()
		view.get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventMouseButton:
		# Named gameplay shortcuts take precedence over a focused button's Space.
		# Mouse shortcuts must also run before a panel consumes their GUI event.
		handle(event)

func handle(event: InputEvent) -> void:
	if view.pregame_open() or settings.visible or _text_focused():
		return
	var handled = true
	if config.matches("layout_edit",event):
		toggle_layout()
	elif blocked():
		return
	elif config.matches("cancel",event):
		view.hand.cancel()
		view.field.clear_interaction()
	elif config.matches("camera_reset",event):
		view.field.reset_camera()
	elif view.state.get("pendingDeliberation") != null:
		return
	elif config.matches("page_prev",event):
		view.hand.change_page(-1)
	elif config.matches("page_next",event):
		view.hand.change_page(1)
	elif config.matches("pause",event):
		view.toggle_battle()
	else:
		handled = false
		for index in 4:
			if config.matches("slot_%d" % (index+1),event):
				view.hand.select_slot(index)
				handled = true
		for pair in [["speed_025",0.25],["speed_05",0.5],["speed_1",1.0],["speed_2",2.0],["speed_3",3.0]]:
			if config.matches(pair[0],event):
				view.set_speed(pair[1])
				handled = true
	if handled:
		view.get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		if view.field.handle_action_event(event):
			view.get_viewport().set_input_as_handled()

static func build_result(owner_view, field_wrap: Control) -> void:
	owner_view.result_box = UI.add(field_wrap,PanelContainer.new(),"Result")
	owner_view.result_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	owner_view.result_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var result = UI.add(owner_view.result_box,VBoxContainer.new(),"Summary")
	owner_view.result_title = UI.label(result,"Winner")
	owner_view.result_reason = UI.label(result,"Reason")
	UI.button(result,"Retry","重試本場",owner_view.reset_round.bind(true))
	UI.button(result,"Next","準備下一場",owner_view.reset_round.bind(false))
