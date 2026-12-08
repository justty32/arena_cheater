extends RefCounted

const CardButton = preload("res://src/ui/arena/hand/card_button.gd")
const CardArt = preload("res://src/ui/arena/card_art.gd")
const Text = preload("res://src/ui/arena/arena_text.gd")
const UI = preload("res://src/ui/shared/widgets.gd")

static func show_page(hand, visible_cards: Array, slot_labels: Array[String], locked: bool) -> void:
	var row: HBoxContainer = hand.cards_row
	var shown: Array[Button] = []
	for slot in visible_cards.size():
		var instance: Dictionary = visible_cards[slot]
		var data: Dictionary = hand.engine.cards[instance.cardId]
		var name_id: String = "Card%d" % instance.id
		var button = row.get_node_or_null(name_id)
		if button == null:
			button = CardButton.new()
			button.hand_id = instance.id
			UI.add(row, button, name_id)
			button.pressed.connect(hand.select_card.bind(instance.id))
		row.move_child(button, slot)
		shown.append(button)
		button.draggable = false
		button.disabled = locked
		button.toggle_mode = true
		button.set_pressed_no_signal(hand.selected == instance.id)
		button.tooltip_text = data.description
		button.icon = CardArt.icon(data.id, data.color)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.modulate = Color(data.color).lightened(0.4)
		var affordable: bool = hand.engine.find_payment(hand.state, data.cost) != null
		var key: String = slot_labels[slot]
		var cost: String = Text.cost(data.cost)
		button.text = "%s  %s\n%s · %s%s" % [key, data.name, data.subtitle, cost, "" if affordable else "（不足）"]
		if hand.panels.compact:
			button.text = "%s %s\n%s%s" % [key, data.name, cost.replace(" ", "").replace("任意", ""), "" if affordable else " ×"]
		button.accessibility_name = "%s，%s，費用 %s。%s" % [key, data.name, cost, data.description]

	for old in row.get_children():
		if old not in shown:
			row.remove_child(old)
			old.queue_free()

	for slot in slot_labels.size():
		var name_id: String = "EmptySlot%d" % (slot + 1)
		var placeholder: Button = row.get_node_or_null(name_id)
		if placeholder == null:
			placeholder = Button.new()
			placeholder.name = name_id
			placeholder.disabled = true
			placeholder.focus_mode = Control.FOCUS_NONE
			placeholder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			placeholder.clip_text = true
			row.add_child(placeholder, false, Node.INTERNAL_MODE_BACK)
		placeholder.visible = slot >= visible_cards.size()
		placeholder.text = slot_labels[slot] + "  空"
		placeholder.accessibility_name = slot_labels[slot] + "，空格"
