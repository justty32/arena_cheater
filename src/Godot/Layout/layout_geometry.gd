extends RefCounted
## Places floating frames, orders scrollable dock contents, and reserves the default field.

const PanelView = preload("layout_panel.gd")
const Store = preload("layout_store.gd")
const GAP = 6.0
const DOCKS = ["bottom", "side"]

var _surface: Control
var _field: Control
var _items: Dictionary
var _panels: Dictionary


func _init(surface: Control, field: Control, items: Dictionary, panels: Dictionary) -> void:
	_surface = surface
	_field = field
	_items = items
	_panels = panels


func arrange(editing: bool, ui_scale: float) -> void:
	if not is_instance_valid(_surface) or _surface.size.x < 1 or _surface.size.y < 1:
		return
	for id: String in _panels:
		var item: Dictionary = _items[id]
		var host: Control = _surface if item.parent == "" else _panels[item.parent].body
		var panel: Control = _panels[id]
		if panel.get_parent() != host:
			panel.reparent(host, false)
		var inherited: float = 1.0 if item.parent == "" else _items[item.parent].scale
		var factor := maxf(Store.MIN_SCALE, ui_scale * inherited * float(item.scale))
		_panels[id].present(editing, item.collapsed, factor)
		if item.parent == "":
			var rect := screen_rect(id)
			panel.position = rect.position
			panel.size = rect.size
	_fit_field()
	for dock: String in DOCKS:
		_arrange_dock(dock)


func screen_rect(id: String, expanded: bool = false) -> Rect2:
	var available := _surface.size
	var item: Dictionary = _items[id]
	var rel: Rect2 = item.rect
	var rect := Rect2(rel.position * available, rel.size * available)
	var default_dock: bool = id in DOCKS and rel == Store.DEFAULTS[id][0]
	if default_dock:
		rect = _default_dock_rect(id)
	elif id in DOCKS or item.parent == "":
		rect.size.y = minf(rect.size.y, available.y * 0.92)
	var minimum := Vector2(PanelView.MIN_WIDTH, PanelView.MIN_HEIGHT).min(available)
	rect.size = rect.size.clamp(minimum, available)
	if item.collapsed and not expanded:
		var expanded_end := rect.end.y
		rect.size.y = minf(PanelView.HEADER, available.y)
		if default_dock and (id == "bottom" or available.x < 760):
			rect.position.y = expanded_end - rect.size.y
	rect.position = rect.position.clamp(Vector2.ZERO, (available - rect.size).max(Vector2.ZERO))
	return rect


func _arrange_dock(dock: String) -> void:
	var dock_panel: PanelView = _panels[dock]
	var horizontal := dock == "bottom"
	var visible_area: Vector2 = dock_panel.scroll.size - Vector2(14, 14)
	var viewport_size := _surface.size
	var cursor := 0.0
	var extent := Vector2.ZERO
	for id: String in children_of(dock):
		var item: Dictionary = _items[id]
		var panel: Control = _panels[id]
		var rect: Rect2 = item.rect
		var module_size := rect.size * viewport_size
		if id == "cards" and is_equal_approx(rect.size.x, Store.DEFAULTS.cards[0].size.x):
			module_size.x = maxf(244, module_size.x)
		if is_equal_approx(rect.size.y, Store.DEFAULTS[id][0].size.y) and horizontal:
			module_size.y = visible_area.y
		if is_equal_approx(rect.size.x, Store.DEFAULTS[id][0].size.x) and not horizontal:
			module_size.x = visible_area.x
		module_size = module_size.max(Vector2(PanelView.MIN_WIDTH, PanelView.MIN_HEIGHT))
		if item.collapsed:
			module_size.y = PanelView.HEADER
		panel.position = Vector2(cursor, 0) if horizontal else Vector2(0, cursor)
		panel.size = module_size
		extent = extent.max(panel.position + panel.size)
		cursor += (module_size.x if horizontal else module_size.y) + GAP
	dock_panel.body.custom_minimum_size = extent


func children_of(parent: String) -> Array:
	var ids: Array = []
	for id: String in _items:
		if _items[id].parent == parent:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _items[a].order < _items[b].order if _items[a].order != _items[b].order else a < b)
	return ids


func relative(rect: Rect2) -> Rect2:
	return Rect2(rect.position / _surface.size, rect.size / _surface.size)


func raise_panel(id: String) -> void:
	var top: String = _items[id].parent
	if top == "":
		top = id
	_surface.move_child(_panels[top], -1)


func _default_dock_rect(id: String) -> Rect2:
	var available := _surface.size
	var narrow := available.x < 760
	var side_width := minf(280, available.x * 0.46)
	var bottom_height := minf(clampf(available.y * 0.38, 220, 300),
		available.y * (0.32 if narrow else 0.46))
	var bottom_top := available.y - bottom_height - GAP
	if id == "bottom":
		var width := available.x - (2 * GAP if narrow else side_width + 3 * GAP)
		return Rect2(GAP, bottom_top, width, bottom_height)
	var side_top := available.y * 0.49 if narrow else GAP
	var side_end := bottom_top - GAP if narrow else available.y - GAP
	if narrow and _items.bottom.rect == Store.DEFAULTS.bottom[0] and _items.bottom.collapsed:
		var offset := maxf(0, bottom_height - PanelView.HEADER)
		side_top += offset
		side_end += offset
	return Rect2(available.x - side_width - GAP, side_top, side_width, maxf(0, side_end - side_top))


func _fit_field() -> void:
	var corner := Vector2.ONE * GAP
	var edge := _surface.size - Vector2.ONE * GAP
	var narrow := _surface.size.x < 760
	if _items.bottom.rect == Store.DEFAULTS.bottom[0]:
		edge.y = minf(edge.y, _panels.bottom.position.y - GAP)
	if _items.side.rect == Store.DEFAULTS.side[0]:
		if narrow:
			edge.y = minf(edge.y, _panels.side.position.y - GAP)
		elif _items.side.collapsed:
			corner.y = _panels.side.position.y + _panels.side.size.y + GAP
		else:
			edge.x = minf(edge.x, _panels.side.position.x - GAP)
	_field.position = _surface.position + corner
	_field.size = (edge - corner).max(Vector2.ONE)
