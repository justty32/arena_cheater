extends RefCounted

var host: Viewport
var check: Callable

func _init(viewport: Viewport, report: Callable) -> void:
	host = viewport
	check = report

func center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)

func field_at(arena, local: Vector2) -> Vector2:
	return arena.field.get_global_transform_with_canvas() * local

func fighter_at(arena, fighter: Dictionary) -> Vector2:
	return field_at(arena, arena.field.body_rect(fighter).get_center())

func move(at: Vector2, buttons: int = 0, relative: Vector2 = Vector2.ZERO, device: int = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.device = device
	event.position = at
	event.global_position = at
	event.relative = relative
	event.button_mask = buttons
	host.push_input(event, true)

func button(at: Vector2, index: MouseButton, down: bool, buttons: int = 0, device: int = 0) -> void:
	var event := InputEventMouseButton.new()
	event.device = device
	event.position = at
	event.global_position = at
	event.button_index = index
	event.button_mask = buttons
	event.factor = 1.0
	event.pressed = down
	host.push_input(event, true)

func click(at: Vector2, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	move(at)
	button(at, index, true, 1 << (index - 1))
	button(at, index, false)

func wheel(at: Vector2, index: MouseButton) -> void:
	move(at)
	button(at, index, true)
	button(at, index, false)

func key_event(code: Key, down: bool = true, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = echo
	return event

func key(code: Key, echo: bool = false, unicode: int = 0) -> void:
	var event := key_event(code, true, echo)
	event.unicode = unicode
	host.push_input(event, true)
	host.push_input(key_event(code, false), true)

func touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	host.push_input(event, true)
	# push_input bypasses the Input singleton and its primary-touch mouse emulation.
	if Input.emulate_mouse_from_touch:
		button(at, MOUSE_BUTTON_LEFT, down, MOUSE_BUTTON_MASK_LEFT if down else 0,
			InputEvent.DEVICE_ID_EMULATION)

func swipe(from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = to
	event.relative = to - from
	host.push_input(event, true)
	if Input.emulate_mouse_from_touch:
		move(to, MOUSE_BUTTON_MASK_LEFT, to - from, InputEvent.DEVICE_ID_EMULATION)

func resources(arena) -> Array:
	var state: Dictionary = arena.state
	return [state.hand.duplicate(true), state.stones.duplicate(true),
		state.deck.duplicate(), state.discard.duplicate(), state.randomState]

func preview_matches_core(arena, target: Dictionary, expected: bool, label: String) -> void:
	var verdict: Dictionary = arena.engine.validate_card_play(
		arena.state, arena.hand.selected, target, arena.hand.stones)
	var preview: Dictionary = arena.field.preview
	check.call(verdict.ok == expected and preview.get("target") == target
		and preview.get("ok") == verdict.ok and preview.get("reason") == verdict.get("reason", ""), label)

func camera(arena, overlay: Control) -> void:
	var field = arena.field
	var victim: Dictionary = arena.state.fighters[2]
	var at := fighter_at(arena, victim)
	var other_id: String = arena.state.fighters[0].id
	arena.select_fighter(other_id)
	var before := resources(arena)
	var initial_pan: Vector2 = field.pan_offset
	var farther := at + Vector2(-34, -19)
	move(at)
	button(at, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	move(farther, MOUSE_BUTTON_MASK_LEFT, farther - at)
	check.call(field.pan_offset.distance_to(initial_pan) > 10.0, "left drag from fighter pans")
	button(farther, MOUSE_BUTTON_RIGHT, true, MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)
	button(farther, MOUSE_BUTTON_RIGHT, false, MOUSE_BUTTON_MASK_LEFT)
	check.call(resources(arena) == before, "right confirmation cannot interrupt left drag")
	move(at, MOUSE_BUTTON_MASK_LEFT, at - farther)
	button(at, MOUSE_BUTTON_LEFT, false)
	check.call(arena.selected_id == other_id, "drag back to origin does not select fighter")
	click(at)
	check.call(arena.selected_id == victim.id, "ordinary left click selects after drag release")

	arena.select_fighter(other_id)
	move(at)
	button(at, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	field.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	button(at, MOUSE_BUTTON_LEFT, false)
	check.call(arena.selected_id == other_id, "focus loss discards pending click")

	move(at)
	button(at, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	var outside := center(overlay)
	move(outside, MOUSE_BUTTON_MASK_LEFT, outside - at)
	move(at, MOUSE_BUTTON_MASK_LEFT, at - outside)
	button(at, MOUSE_BUTTON_LEFT, false)
	check.call(arena.selected_id == other_id, "leaving the field cancels selection even after returning")

	var local: Vector2 = field.get_global_transform_with_canvas().affine_inverse() * at
	var world: Vector2 = field.world_point(local)
	var original_zoom: float = field.zoom
	wheel(at, MOUSE_BUTTON_WHEEL_UP)
	check.call(field.zoom > original_zoom and field.project(world).distance_to(local) < 1.0,
		"wheel zoom keeps its world anchor within one pixel")
	var zoomed: float = field.zoom
	var pan: Vector2 = field.pan_offset
	var panel_at := center(overlay)
	wheel(panel_at, MOUSE_BUTTON_WHEEL_UP)
	check.call(field.zoom == zoomed and field.pan_offset == pan, "UI wheel does not affect field camera")

	var config = arena.controls.config
	check.call(config.rebind("zoom_in", key_event(KEY_Z)), "can bind zoom to keyboard")
	wheel(at, MOUSE_BUTTON_WHEEL_UP)
	check.call(field.zoom == zoomed, "rebound wheel no longer zooms")
	key(KEY_Z)
	check.call(field.zoom > zoomed and field.project(world).distance_to(local) < 1.0,
		"new zoom key follows the field cursor")
	check.call(config.restore_binding("zoom_in"), "restore default zoom binding in memory")
	for factor: float in [-100.0, 0.0, 100.0]:
		field.reset_camera()
		field.zoom_at(local, factor)
		field.pan_by(Vector2(25, -18))
		var sample := Vector2(2.1, -3.3)
		check.call(field.world_point(field.project(sample)).distance_to(sample) < 0.001,
			"projection round trip at zoom %s with nonzero pan" % field.zoom)
	key(KEY_HOME)
	check.call(is_equal_approx(field.zoom, 1.0) and field.pan_offset.is_zero_approx(),
		"camera reset shortcut restores full field")

	global_mouse_shortcuts(arena, at, overlay)

func global_mouse_shortcuts(arena, field_position: Vector2, panel: Control) -> void:
	var config = arena.controls.config
	var pause: InputEventMouseButton = InputEventMouseButton.new()
	pause.button_index = MOUSE_BUTTON_XBUTTON1
	pause.pressed = true
	check.call(config.rebind("pause", pause), "can bind pause to mouse side button 1")
	var seed: int = arena.state.seed
	var round_number: int = arena.round_number

	move(field_position)
	var on_field: bool = host.gui_get_hovered_control() == arena.field
	click(field_position, MOUSE_BUTTON_XBUTTON1)
	check.call(on_field and arena.state.status == "running"
		and arena.state.seed == seed and arena.round_number == round_number and not arena.pregame_open(),
		"side button 1 over the field resumes without replacing the round")

	var panel_position: Vector2 = center(panel)
	move(panel_position)
	var on_panel: bool = host.gui_get_hovered_control() == panel
	click(panel_position, MOUSE_BUTTON_XBUTTON1)
	check.call(on_panel and arena.state.status == "paused"
		and arena.state.seed == seed and arena.round_number == round_number and not arena.pregame_open(),
		"side button 1 over the panel pauses without replacing the round")
	check.call(config.restore_binding("pause"), "restore default pause binding in memory")

	var cancel: InputEventMouseButton = InputEventMouseButton.new()
	cancel.button_index = MOUSE_BUTTON_XBUTTON2
	cancel.pressed = true
	check.call(config.rebind("cancel", cancel), "can bind cancel to mouse side button 2")
	var selected: int = arena.hand.selected
	var before: Array = resources(arena)
	move(field_position)
	var aiming: bool = selected >= 0 and arena.field.preview.get("hand_id") == selected
	click(field_position, MOUSE_BUTTON_XBUTTON2)
	check.call(aiming and arena.hand.selected == -1 and arena.field.preview.is_empty()
		and resources(arena) == before,
		"side button 2 over the field clears active aim without spending")
	check.call(config.restore_binding("cancel"), "restore default cancel binding in memory")
	if arena.hand.selected != selected:
		key(KEY_1)

func keyboard(arena) -> void:
	var initial: Array = arena.state.hand.duplicate(true)
	var hand = arena.hand
	var config = arena.controls.config
	var reset: Button = arena.find_child("Reset", true, false)
	reset.grab_focus()
	var seed: int = arena.state.seed
	var round_number: int = arena.round_number
	key(KEY_SPACE)
	check.call(arena.state.status == "running" and arena.state.seed == seed
		and arena.round_number == round_number and not arena.pregame_open(),
		"Space resumes battle without activating focused Reset")
	key(KEY_SPACE)
	check.call(arena.state.status == "paused" and arena.state.seed == seed
		and arena.round_number == round_number and not arena.pregame_open(),
		"Space pauses without restarting through focused Reset")

	check.call(initial.size() == 3, "four slots preserve the three-card opening")
	for count: int in [3, 4, 5, 8]:
		arena.state.hand = initial.duplicate(true)
		while arena.state.hand.size() < count:
			arena.state.hand.append({"id": 100000 + arena.state.hand.size(), "cardId": initial[0].cardId})
		arena.refresh()
		hand.refresh(true)
		for index in count:
			var slot := index % 4
			if index == 4:
				key(KEY_E, true)
				check.call(hand.page == 0 and hand.selected == arena.state.hand[3].id,
					"echo does not turn the page or cancel aim")
				key(KEY_E)
				check.call(hand.page == 1 and hand.selected == -1, "page turn cancels aim")
			key((KEY_1 + slot) as Key)
			check.call(hand.selected == arena.state.hand[index].id,
				"%d-card hand maps slot %d to instance %d" % [count, slot + 1, index])
		if count % 4 != 0:
			var selected: int = hand.selected
			key((KEY_1 + count % 4) as Key)
			check.call(hand.selected == selected, "empty slot leaves the selected instance intact")
		key(KEY_E)
		check.call(hand.page == floori((count - 1) / 4.0), "next page clamps at the last page")
		if count < 8:
			key(KEY_Q)

	var seed_command: Button = arena.find_child("LoadSeed",true,false)
	click(center(seed_command))
	var window: Window = arena.pregame
	check.call(window.visible,"seed command opens the pregame text field")
	var modal = get_script().new(window,check)
	var seed_input: LineEdit = arena.seed_input
	seed_input.grab_focus()
	seed_input.clear()
	var selected_id: int = hand.selected
	var page: int = hand.page
	var before := resources(arena)
	for letter in "1234QE":
		modal.key(OS.find_keycode_from_string(letter), false, letter.unicode_at(0))
	check.call(seed_input.text == "1234QE", "seed input receives numeric and paging keys as text")
	check.call(hand.selected == selected_id and hand.page == page and resources(arena) == before,
		"typing in seed input does not select, page, or cast")
	modal.key(KEY_ESCAPE)
	check.call(not window.visible,"Escape closes the seed draft")
	arena.state.hand = initial
	hand.refresh(true)
	arena.refresh()
	check.call(hand.page == 0 and hand.selected == -1, "disappearing last page clamps and clears removed selection")

	key(KEY_1)
	var first_id: int = initial[0].id
	key(KEY_1, true)
	check.call(hand.selected == first_id, "slot key echo does not toggle the selected card")
	key(KEY_ESCAPE)
	check.call(config.rebind("slot_1", key_event(KEY_X)), "can rebind first slot in memory")
	key(KEY_1)
	check.call(hand.selected == -1, "previous slot shortcut stops working")
	key(KEY_X)
	var first_button: Button = hand.cards_row.get_child(0)
	check.call(hand.selected == first_id and first_button.text.begins_with(config.binding_label("slot_1")),
		"new shortcut selects the card and updates its label")
	check.call(config.restore_binding("slot_1"), "restore first slot binding in memory")
	key(KEY_ESCAPE)

func settings_capture(arena) -> void:
	var hand = arena.hand
	var initial: Array = arena.state.hand.duplicate(true)
	for index in 2:
		arena.state.hand.append({"id":100020 + index,"cardId":initial[0].cardId})
	hand.refresh(true)
	key(KEY_1)
	var settings: Window = arena.controls.settings
	click(center(arena.find_child("InputSettings", true, false)))
	check.call(settings.visible, "settings opens through viewport click")
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	var modal = get_script().new(settings, check)
	var slot_binding: Button = settings.find_child("slot_1", true, false)
	slot_binding.grab_focus()
	modal.key(KEY_ENTER)
	var before := resources(arena)
	var selected: int = arena.hand.selected
	var page: int = arena.hand.page
	# E conflicts with page_next, so capture reaches the conflict UI without saving.
	modal.key(KEY_E)
	var prompt: Label = settings.find_child("CapturePrompt", true, false)
	check.call(prompt.visible and prompt.text.contains("下一頁"),
		"settings intercepts E for binding conflict")
	check.call(arena.hand.page == page and arena.hand.selected == selected and resources(arena) == before,
		"settings capture does not page, select, or spend")
	await host.get_tree().process_frame
	var close: Button = settings.find_child("Close", true, false)
	close.grab_focus()
	modal.key(KEY_ENTER)
	check.call(not settings.visible, "settings closes without applying the conflicting binding")
	key(KEY_E)
	check.call(hand.page == 1, "page shortcut works again after closing settings")
	arena.state.hand = initial
	hand.refresh(true)
	arena.refresh()
