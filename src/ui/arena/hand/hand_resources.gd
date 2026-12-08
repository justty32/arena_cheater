extends RefCounted

const UI = preload("res://src/ui/shared/widgets.gd")
const Text = preload("res://src/ui/arena/arena_text.gd")

static func show_stones(row: HFlowContainer, summary_label: Label, available: Array, selected: Array,
		locked: bool, toggle: Callable) -> void:
	var counts: Dictionary = {}
	var owned: Array[int] = []
	for stone in available:
		counts[stone.color] = counts.get(stone.color, 0) + 1
		owned.append(stone.id)
		var name_id: String = "Stone%d" % stone.id
		var button: Button = row.get_node_or_null(name_id)
		if button == null:
			button = UI.button(row, name_id, "", toggle.bind(stone.id))
			button.set_meta("stone_id", stone.id)
		button.text = Text.COLORS[stone.color]
		button.toggle_mode = true
		button.set_pressed_no_signal(stone.id in selected)
		button.disabled = locked
		button.modulate = Color(Text.TINTS[stone.color])

	for old in row.get_children():
		if old.get_meta("stone_id") not in owned:
			row.remove_child(old)
			old.queue_free()

	var summary: Array[String] = []
	for color in Text.COLORS:
		if counts.has(color):
			summary.append("%s %d" % [Text.COLORS[color], counts[color]])
	summary_label.text = "魔法石袋　" + "　".join(summary)
