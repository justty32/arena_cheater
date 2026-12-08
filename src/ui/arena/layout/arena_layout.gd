extends Control
## Mounts the arena's existing controls into movable, persistent panels.

signal editing_changed(enabled: bool)
signal message(text: String)
signal ui_scale_changed(value: float)

const UI = preload("res://src/ui/shared/widgets.gd")
const PanelView = preload("layout_panel.gd")
const Store = preload("layout_store.gd")
const Geometry = preload("layout_geometry.gd")
const Gesture = preload("layout_gesture.gd")
const DOCKS = ["bottom", "side"]
const TITLES = {
	"bottom": "操作", "side": "資訊", "cards": "手牌",
	"payment": "魔法石與支付", "effect": "法術說明", "exchange": "棄牌換石",
	"roster": "鬥士名單", "inspector": "鬥士詳情", "support": "支持者", "log": "戰報",
	"opponents": "對手巫師",
}

var input_config
var save_path := "user://arena-layout.json"

var _surface: Control
var _panels: Dictionary = {}
var _items: Dictionary = {}
var _geometry: Geometry
var _gesture: Gesture
var _view: Control
var _editing := false
var _ui_scale := 1.0


func install(view: Control) -> void:
	if is_instance_valid(_view):
		return
	_view = view
	if get_parent() == null:
		view.add_child(self)
	name = "ArenaLayout"
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var saved := Store.read(save_path)
	_items = saved.items
	_ui_scale = saved.scale
	var field: Control = view.get("field")
	var field_panel: Control = field.get_parent()
	_take(field_panel, self)
	field.custom_minimum_size = Vector2.ZERO
	field_panel.clip_contents = true

	var commands := _make_commands(view)
	_surface = UI.add(self, Control.new(), "Panels")
	_surface.mouse_filter = MOUSE_FILTER_IGNORE
	_surface.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_surface.offset_top = commands.offset_bottom
	move_child(commands, -1)
	_geometry = Geometry.new(_surface, field_panel, _items, _panels)
	_gesture = Gesture.new(self, _geometry)
	_surface.resized.connect(_arrange)

	for id: String in TITLES:
		_make_panel(id)
	var hand: Control = view.get("hand")
	var support_name: Control = view.get("support_name")
	var detail: Control = view.get("detail")
	var pager: Control = null
	if "pager" in hand:
		pager = hand.get("pager")
	# Preserve functional groups such as SupportSummary and Inspector, including their buttons.
	_fill("cards", [hand.get("cards_row"), pager, hand.get("offers"),
		hand.get("upcoming"), view.get("feedback"), view.get("recent")])
	_fill("payment", [hand.get("stone_summary"), hand.get("payment"), hand.get("stones_row")])
	_fill("effect", [hand.get("effect"), hand.get("actions")])
	_fill("exchange", [hand.get("exchange_actions")])
	_fill("roster", [view.get("roster")])
	_fill("inspector", [detail.get_parent()])
	_fill("support", [support_name.get_parent(), view.get("support_hp")])
	_fill("log", [view.get("logs")])
	_fill("opponents", [view.get("opponent_panel")])

	var page := view.get_node_or_null("Page") as Control
	if page != null:
		page.hide()
	hand.hide()
	_arrange()


func _make_commands(view: Control) -> Control:
	var scroll := ScrollContainer.new()
	UI.add(self, scroll, "Commands")
	scroll.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	scroll.offset_bottom = 68.0
	scroll.follow_focus = true
	scroll.mouse_force_pass_scroll_events = false
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var rows := VBoxContainer.new()
	UI.add(scroll, rows, "Rows")
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	var toggle: Control = view.get("toggle")
	_take(toggle.get_parent(), rows)
	var status := HBoxContainer.new()
	UI.add(rows, status, "Status")
	_take(view.get("speed_box"), status)
	var clock: Label = view.get("clock_label")
	_take(clock, status)
	clock.size_flags_horizontal = SIZE_FILL
	clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	return scroll


func _take(node: Control, parent: Control) -> void:
	if node.get_parent() != parent:
		node.reparent(parent, false)
	node.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	node.size_flags_horizontal = SIZE_EXPAND_FILL


func _fill(id: String, controls: Array) -> void:
	var body: Control = _panels[id].body
	for control in controls:
		if control != null:
			_take(control, body)


func _make_panel(id: String) -> void:
	var panel := PanelView.new()
	panel.name = id
	_surface.add_child(panel)
	panel.build(TITLES[id], id in DOCKS)
	_panels[id] = panel
	panel.title_handle.gui_input.connect(_gesture.begin.bind(id, false))
	panel.grip.gui_input.connect(_gesture.begin.bind(id, true))
	panel.collapse_button.pressed.connect(_toggle_collapsed.bind(id))
	var menu: PopupMenu = panel.options.get_popup()
	menu.add_item("拆出", 1)
	menu.add_item("歸位", 2)
	menu.add_item("重設此模組", 3)
	menu.add_separator()
	for percent in [75, 100, 125, 150, 175, 200]:
		menu.add_radio_check_item("%d%%" % percent, percent)
	panel.options.about_to_popup.connect(_update_menu.bind(id))
	menu.id_pressed.connect(_choose_option.bind(id))


func _update_menu(id: String) -> void:
	var menu: PopupMenu = _panels[id].options.get_popup()
	menu.set_item_disabled(0, _items[id].parent == "")
	menu.set_item_disabled(1, id in DOCKS or _items[id].parent != "")
	for index in range(4, menu.item_count):
		menu.set_item_checked(index, is_equal_approx(_items[id].scale, menu.get_item_id(index) / 100.0))


func _choose_option(option: int, id: String) -> void:
	if not _editing:
		return
	match option:
		1:
			var panel: Control = _panels[id]
			var at := _surface.get_global_transform_with_canvas().affine_inverse() * panel.get_global_transform_with_canvas().origin
			var item: Dictionary = _items[id]
			item.parent = ""
			item.rect = _geometry.relative(Rect2(at + Vector2(18, -20), panel.size))
		2:
			_items[id].parent = Store.DEFAULTS[id][1]
			_items[_items[id].parent].collapsed = false
		3:
			_items[id] = Store.default_item(id)
		_:
			_items[id].scale = Store.valid_scale(option / 100.0)
	_arrange()
	_geometry.raise_panel(id)
	_reveal_in_dock.call_deferred(id)
	_save()


func set_editing(enabled: bool) -> void:
	if _editing == enabled:
		return
	if _gesture != null:
		_gesture.cancel()
	_editing = enabled
	_arrange()
	editing_changed.emit(enabled)


func toggle_editing() -> void:
	set_editing(not _editing)


func is_editing() -> bool:
	return _editing


func cancel_gesture() -> void:
	if _gesture != null:
		_gesture.cancel()


func set_ui_scale(value: float) -> void:
	var next := Store.valid_scale(value)
	if is_equal_approx(_ui_scale, next):
		return
	_ui_scale = next
	_arrange()
	_save()
	ui_scale_changed.emit(_ui_scale)


func get_ui_scale() -> float:
	return _ui_scale


func reset_layout() -> void:
	if _gesture != null:
		_gesture.cancel()
	for id: String in _items:
		_items[id] = Store.default_item(id)
	_ui_scale = 1.0
	_arrange()
	_save()
	ui_scale_changed.emit(_ui_scale)


func ensure_module(id: String) -> void:
	if id == "detail":
		id = "inspector"
	if not _panels.has(id):
		return
	var parent: String = _items[id].parent
	var changed: bool = _items[id].collapsed or (parent != "" and _items[parent].collapsed)
	_items[id].collapsed = false
	if parent != "":
		_items[parent].collapsed = false
	_arrange()
	_geometry.raise_panel(id)
	_reveal_in_dock.call_deferred(id)
	if changed:
		_save()


func _reveal_in_dock(id: String) -> void:
	var parent: String = _items[id].parent
	if parent != "" and _panels[id].is_visible_in_tree():
		# A tall module can exceed the dock viewport. Reveal its title row.
		_panels[parent].scroll.ensure_control_visible(_panels[id].title_handle)


func _toggle_collapsed(id: String) -> void:
	_items[id].collapsed = not _items[id].collapsed
	_arrange()
	_geometry.raise_panel(id)
	_save()


func _save() -> void:
	if _items.is_empty():
		return
	var error := Store.write(save_path, _items, _ui_scale)
	if error != OK:
		message.emit("布局尚未保存（%s）。" % error_string(error))


func _arrange() -> void:
	if _geometry != null and _panels.size() == TITLES.size():
		_geometry.arrange(_editing, _ui_scale)


func _input(event: InputEvent) -> void:
	if _editing and not _view.call("pregame_open"):
		_gesture.route(event)


func _notification(what: int) -> void:
	if _gesture != null and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_MOUSE_EXIT, NOTIFICATION_VISIBILITY_CHANGED]:
		_gesture.cancel()
