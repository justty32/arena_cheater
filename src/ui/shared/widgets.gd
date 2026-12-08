extends RefCounted

static func add(parent: Node, control: Control, id: String) -> Control:
	control.name = id
	parent.add_child(control)
	return control

static func button(parent: Node, id: String, caption: String, action: Callable) -> Button:
	var b = Button.new()
	add(parent, b, id)
	b.text = caption
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	return b

static func label(parent: Node, id: String, caption: String = "") -> Label:
	var l = Label.new()
	add(parent, l, id)
	l.text = caption
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func scroll_tab(tabs: TabContainer, caption: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = caption
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return content

static func caption_row(parent: Control, caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	label(row, "Label", caption)
	return row

static func spin_box(parent: Control, minimum: float, maximum: float, increment: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = increment
	parent.add_child(spin)
	return spin

static func box(color: Color, border: Color) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s

static func theme() -> Theme:
	var t = Theme.new()
	t.default_font = preload("res://assets/fonts/arena-sans-tc.ttf")
	t.default_font_size = 15
	t.set_stylebox("normal","Button",box(Color("#223532"),Color("#48605a")))
	t.set_stylebox("hover","Button",box(Color("#304c45"),Color("#a0b6a5")))
	t.set_stylebox("pressed","Button",box(Color("#695031"),Color("#e4c481")))
	t.set_stylebox("disabled","Button",box(Color("#202728"),Color("#35403b")))
	t.set_stylebox("panel","PanelContainer",box(Color("#172523"),Color("#465b51")))
	t.set_color("font_color","Label",Color("#e6e9dc"))
	return t

static func meter(parent: Node,id: String,tint: Color) -> ProgressBar:
	var bar = ProgressBar.new()
	add(parent,bar,id)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 5
	var fill = StyleBoxFlat.new()
	fill.bg_color = tint
	bar.add_theme_stylebox_override("fill",fill)
	return bar
