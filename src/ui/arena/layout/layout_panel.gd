extends Panel
## A compact title bar stays reachable while the scrollable content scales.

const UI = preload("res://src/ui/shared/widgets.gd")
const HEADER = 34.0
const MIN_WIDTH = 124.0
const MIN_HEIGHT = 74.0
const GRIP = 22.0

var title_handle: Label
var grip: Label
var collapse_button: Button
var options: MenuButton
var scroll: ScrollContainer
var body: Control
var _content_scale := 1.0
var _dock := false
var _caption := ""
var _editing := false


func build(caption: String, dock: bool) -> void:
	_dock = dock
	_caption = caption
	clip_contents = true
	mouse_force_pass_scroll_events = false
	add_theme_stylebox_override("panel", UI.box(Color("#172523"), Color("#52675c")))
	var header = UI.add(self, HBoxContainer.new(), "Header")
	header.mouse_filter = MOUSE_FILTER_PASS
	header.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	header.offset_left = 4
	header.offset_right = -4
	header.offset_bottom = HEADER
	header.add_theme_constant_override("separation", 2)
	title_handle = UI.add(header, Label.new(), "Title")
	title_handle.text = caption
	title_handle.clip_text = true
	title_handle.size_flags_horizontal = SIZE_EXPAND_FILL
	title_handle.mouse_filter = MOUSE_FILTER_STOP
	title_handle.mouse_force_pass_scroll_events = false
	options = UI.add(header, MenuButton.new(), "Options")
	options.text = "⋯"
	options.tooltip_text = "視窗選項"
	options.focus_mode = FOCUS_ALL
	collapse_button = UI.add(header, Button.new(), "Collapse")
	scroll = UI.add(self, ScrollContainer.new(), "Scroll")
	scroll.follow_focus = true
	scroll.mouse_force_pass_scroll_events = not dock
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body = Control.new() if dock else VBoxContainer.new()
	UI.add(scroll, body, "Body")
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.size_flags_vertical = SIZE_EXPAND_FILL
	grip = UI.add(self, Label.new(), "Resize")
	grip.text = "◢"
	grip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grip.mouse_filter = MOUSE_FILTER_STOP
	grip.mouse_force_pass_scroll_events = false
	grip.mouse_default_cursor_shape = CURSOR_FDIAGSIZE
	grip.tooltip_text = "拖曳調整尺寸"
	resized.connect(_fit)


func present(editing: bool, collapsed: bool, content_scale: float) -> void:
	_editing = editing
	_content_scale = content_scale
	title_handle.mouse_default_cursor_shape = CURSOR_MOVE if editing else CURSOR_ARROW
	collapse_button.text = "+" if collapsed else "−"
	collapse_button.tooltip_text = "展開" if collapsed else "折疊"
	collapse_button.accessibility_name = collapse_button.tooltip_text + _caption
	title_handle.text = _summary() if collapsed else _caption
	title_handle.tooltip_text = title_handle.text
	collapse_button.tooltip_text += " · " + title_handle.tooltip_text
	scroll.visible = not collapsed
	options.visible = editing
	grip.visible = editing and not collapsed
	_fit()


func _summary() -> String:
	if _dock:
		return "%s · %d 個模組" % [_caption, body.get_child_count()]
	for child in body.get_children():
		if child.name == "Cards":
			return "%s · %d 張" % [_caption, child.get_child_count()]
		if child is Label and child.visible and not child.text.strip_edges().is_empty():
			return "%s · %s" % [_caption, child.text.get_slice("\n", 0).left(64)]
	return _caption


func _fit() -> void:
	var padding = Vector2(5, HEADER + 2)
	var usable = (size - padding - Vector2(5, 5)).max(Vector2.ONE)
	if _editing:
		usable.y = maxf(1, usable.y - GRIP)
	var factor = 1.0 if _dock else _content_scale
	scroll.position = padding
	scroll.scale = Vector2.ONE * factor
	scroll.size = usable / factor
	grip.position = size - Vector2(GRIP + 2, GRIP + 2)
	grip.size = Vector2.ONE * GRIP
