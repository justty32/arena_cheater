extends SceneTree
## godot --headless --path . --script res://tests/GodotUI/hand_pages_cases.gd

const Core = preload("res://src/sim/arena/engine.gd")
const Hand = preload("res://src/ui/arena/hand/arena_hand.gd")
const InputConfig = preload("res://src/ui/input/input_config.gd")

var host: SubViewport
var engine
var failures: int = 0
var checks: int = 0
var frames: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _process(_delta: float) -> bool:
	frames += 1
	if frames > 300:
		printerr("Hand pagination runner timed out")
		quit(1)
	return false

func _run() -> void:
	host = SubViewport.new()
	host.size = Vector2i(1000, 700)
	root.add_child(host)
	engine = Core.new()
	for test in [page_sizes_and_slots, page_rebindings_and_click, page_shrink_after_play,
			exchange_payment_survives_navigation, confirm_delegates_and_respects_phase]:
		var completed = await test.call()
		if completed != true:
			check(false, "case stopped before returning: " + str(test.get_method()))
	print("%d hand pagination checks, %d failures" % [checks, failures])
	quit(0 if checks > 0 and failures == 0 else 1)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _fixture(count: int) -> Dictionary:
	var state: Dictionary = engine.create_arena(42)
	engine.toggle_arena(state)
	state.hand.clear()
	for slot in count:
		state.hand.append({"id": state.nextId, "cardId": "lightning"})
		state.nextId += 1
	var hand = Hand.new()
	hand.input_config = InputConfig.new()
	host.add_child(hand)
	hand.bind(engine, state)
	return {"hand": hand, "state": state}

func _ids(hand) -> Array:
	return hand.cards_row.get_children().map(func(button): return button.hand_id)

func _page_label(hand) -> String:
	return hand.pager.get_node("PageCount").text

func _event_key(keycode: int) -> InputEventKey:
	var event = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event

func _click(button: Button) -> void:
	var position: Vector2 = button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		host.push_input(event, true)

func page_sizes_and_slots() -> bool:
	check(engine.create_arena(42).hand.size() == 3, "formal opening hand remains three")
	for count in [3, 4, 5, 8]:
		var sample = _fixture(count)
		var hand = sample.hand
		var original: Dictionary = sample.state.duplicate(true)
		var ids: Array = sample.state.hand.map(func(instance): return instance.id)
		var pages: int = 1 if count <= 4 else 2
		var changes: Array = []
		hand.changed.connect(func(): changes.append(hand.selected))
		for index in pages:
			var visible: Array = ids.slice(index * 4, index * 4 + 4)
			check(_ids(hand) == visible, "%d cards page %d shows expected instance IDs" % [count, index])
			check(_page_label(hand) == "%d / %d" % [index + 1, pages], "page indicator")
			for slot in range(4):
				var placeholder: Button = hand.cards_row.get_node("EmptySlot%d" % (slot + 1))
				check(placeholder.disabled and placeholder.visible == (slot >= visible.size()), "unoccupied slots use disabled placeholders")
				var before: int = hand.selected
				var stones: Array = hand.stones.duplicate()
				var events: int = changes.size()
				hand.select_slot(slot)
				if slot < visible.size():
					check(hand.selected == visible[slot], "same-name card selects exact slot instance")
					var card = hand.cards_row.get_child(slot)
					check(not card.draggable and card._get_drag_data(Vector2.ZERO) == null, "cards cannot start drag")
				else:
					check(hand.selected == before and hand.stones == stones and changes.size() == events, "empty slot is a no-op")
			var kept_id: int = hand.selected
			var paid: Array = hand.stones.duplicate()
			var observed: int = changes.size()
			hand.change_page(-1 if index == 0 else 1)
			check(hand.page == index and hand.selected == kept_id and hand.stones == paid
				and changes.size() == observed, "boundary flip leaves aim and payment untouched")
			if index + 1 < pages:
				hand.change_page(1)
				check(hand.page == index + 1 and hand.selected == -1 and hand.stones.is_empty(), "real flip cancels aim")
		check(sample.state == original, "slot and page navigation never spend or reorder core resources")
		hand.free()
	return true

func page_rebindings_and_click() -> bool:
	var sample = _fixture(5)
	var hand = sample.hand
	var previous: Button = hand.pager.get_node("PreviousPage")
	var next: Button = hand.pager.get_node("NextPage")
	check(previous.text.ends_with("Q") and next.text.ends_with("E"), "shows default previous and next bindings")
	check(hand.input_config.rebind("page_prev", _event_key(KEY_Z)), "rebind previous")
	check(hand.input_config.rebind("page_next", _event_key(KEY_X)), "rebind next")
	check(hand.input_config.rebind("slot_1", _event_key(KEY_B)), "rebind first slot")
	check(previous.text.ends_with("Z") and next.text.ends_with("X"), "pager labels update from config")
	check(hand.cards_row.get_child(0).text.begins_with("B "), "slot label updates")
	hand.size.x = 900
	await process_frame
	await process_frame
	_click(next)
	check(hand.page == 1 and not previous.disabled and next.disabled, "pointer next page updates both controls")
	_click(previous)
	check(hand.page == 0 and previous.disabled and not next.disabled, "pointer previous page works")
	var reordered = VBoxContainer.new()
	hand.add_child(reordered)
	hand.cards_row.reparent(reordered)
	hand.pager.reparent(reordered)
	hand.change_page(1)
	check(_page_label(hand) == "2 / 2" and _ids(hand) == [sample.state.hand[4].id], "reparented hand controls still update")
	hand.free()
	return true

func page_shrink_after_play() -> bool:
	var sample = _fixture(8)
	var hand = sample.hand
	var state: Dictionary = sample.state
	hand.change_page(1)
	hand.select_slot(2)
	var selected: int = hand.selected
	var selected_button = hand.cards_row.get_child(2)
	state.stones[0].color = "red"
	hand.refresh()
	check(is_same(hand.cards_row.get_child(2), selected_button) and hand.selected == selected, "resource refresh retains stable selected button")
	hand.auto_pay()
	check(hand.play({"fighterId": state.fighters[0].id}), "can play current-page card")
	check(hand.page == 1 and not (selected in _ids(hand)), "play and replacement keep valid page")
	hand.select_slot(0)
	state.hand.resize(4)
	hand.refresh()
	check(hand.page == 0 and _page_label(hand) == "1 / 1" and hand.selected == -1, "vanishing last page clamps and removes stale aim")
	check(_ids(hand) == state.hand.map(func(instance): return instance.id), "clamped page has current IDs")
	hand.bind(engine, state)
	check(hand.page == 0, "binding a round starts on first page")
	hand.free()
	return true

func exchange_payment_survives_navigation() -> bool:
	var sample = _fixture(5)
	var hand = sample.hand
	var state: Dictionary = sample.state
	hand.begin_exchange()
	hand.select_slot(0)
	hand.toggle_stone(state.stones[0].id)
	var before: Dictionary = state.duplicate(true)
	var selected: int = hand.selected
	var payment: Array = hand.stones.duplicate()
	hand.change_page(1)
	check(hand.exchange and hand.selected == selected and hand.stones == payment, "browsing preserves exchange payment and selected instance")
	hand.select_slot(0)
	check(hand.selected == state.hand[4].id and hand.stones == payment, "changing exchange card preserves selected stones")
	check(state == before, "browsing and selecting do not spend or draw")
	hand.free()
	return true

func confirm_delegates_and_respects_phase() -> bool:
	var sample = _fixture(5)
	var hand = sample.hand
	var state: Dictionary = sample.state
	state.hand[1].cardId = "deliberate"
	state.stones[0].color = "blue"
	state.stones[1].color = "red"
	hand.refresh()
	var received: Array = []
	hand.confirm_requested.connect(func(): received.append(hand.selected))
	hand.select_slot(0)
	var button: Button = hand.actions.get_node("ConfirmCast")
	var before: Dictionary = state.duplicate(true)
	button.pressed.emit()
	check(received == [hand.selected] and state == before, "touch confirmation delegates without choosing a target or spending")
	hand.begin_exchange()
	hand.select_slot(1)
	check(hand.actions.get_node_or_null("SelfPay") == null and hand.actions.get_node_or_null("ConfirmCast") == null, "exchange shows no cast action")
	check(not hand.play({}) and state == before, "exchange blocks self play")
	hand.cancel()
	hand.select_slot(1)
	var self_pay: Button = hand.actions.get_node("SelfPay")
	self_pay.pressed.emit()
	check(state.get("pendingDeliberation") != null, "explicit self payment opens an offer")
	before = state.duplicate(true)
	hand.change_page(1)
	hand.select_slot(0)
	check(not hand.play({}) and state == before and hand.page == 0 and hand.selected == -1, "pending offer blocks page, slot and play")
	check(not hand.pager.visible and received.size() == 1, "pending offer shows no pager or extra confirm")
	hand.free()
	return true
