extends RefCounted

const Controls = preload("res://tests/GodotUI/integration_controls.gd")

var input: Controls
var press: Callable
var settle: Callable

func _init(controls: Controls, press_button: Callable, settle_layout: Callable) -> void:
	input = controls
	press = press_button
	settle = settle_layout

func run(arena) -> void:
	var hand = arena.hand
	var field = arena.field
	for id in ["payment","effect","exchange","cards","roster"]:
		arena.layout_host.ensure_module(id)
	await settle.call()
	var first: Dictionary = arena.state.hand[0]
	first.cardId = "lightning"
	arena.state.stones[0].color = "red"
	hand.refresh(true)
	press.call(hand.cards_row.get_child(0))
	input.check.call(hand.selected == first.id and hand.stones.size() == 1,"card selection and automatic payment")
	var victim: Dictionary = arena.state.fighters[2]
	victim.x = -2.0
	victim.y = -0.5
	arena.refresh()
	await settle.call()
	input.camera(arena, arena.toggle)
	var at := input.fighter_at(arena, victim)
	input.move(input.field_at(arena,field.project(Vector2.ZERO)))
	input.preview_matches_core(arena, {}, false, "empty fighter aim is invalid")
	var hp: float = victim.hp
	var count: int = arena.state.stones.size()
	var before := input.resources(arena)
	press.call(arena.roster.get_child(2))
	input.click(at)
	input.check.call(arena.selected_id == victim.id and victim.hp == hp and input.resources(arena) == before,
		"roster and left-field selection never cast an affordable card")

	var stone_id: int = hand.stones[0]
	press.call(hand.stones_row.get_node("Stone%d" % stone_id))
	input.check.call(hand.stones.is_empty(),"deselect payment")
	input.move(at)
	input.preview_matches_core(arena, {"fighterId": victim.id}, false, "invalid payment matches core and preview")
	input.check.call(hand.stones.is_empty() and field.preview_message.contains("×"),"hover preserves manual payment and explains rejection")
	input.button(at,MOUSE_BUTTON_RIGHT,true,MOUSE_BUTTON_MASK_RIGHT)
	input.move(at + Vector2(28,-12),MOUSE_BUTTON_MASK_RIGHT,Vector2(28,-12))
	input.button(at + Vector2(28,-12),MOUSE_BUTTON_RIGHT,false)
	input.check.call(victim.hp == hp and hand.selected == first.id and input.resources(arena) == before,
		"invalid right drag leaves HP, hand, payment, deck and RNG intact")
	input.check.call(is_zero_approx(field._wizards.player_light),"rejected payment does not light the player's staff")

	press.call(hand.actions.get_node("AutoPay"))
	input.move(at)
	input.preview_matches_core(arena, {"fighterId": victim.id}, true, "valid lightning preview uses the inspected target")
	arena.layout_host.set_editing(true)
	input.click(at,MOUSE_BUTTON_RIGHT)
	input.check.call(victim.hp == hp and input.resources(arena) == before and arena.state.status == "paused",
		"layout editing blocks confirmation without resuming")
	arena.layout_host.set_editing(false)
	input.click(at,MOUSE_BUTTON_RIGHT)
	input.check.call(victim.hp < hp and first not in arena.state.hand,"right confirm resolves paused targeted spell")
	input.check.call(field._wizards.player_light > 0.0,"committed lightning lights the player's staff")
	input.check.call(arena.state.stones.size() == count+1,"one spent and two drawn")
	var after_cast := input.resources(arena)
	var after_hp: float = victim.hp
	input.click(at,MOUSE_BUTTON_RIGHT)
	input.check.call(victim.hp == after_hp and input.resources(arena) == after_cast,"successful right confirmation cannot spend twice")

	press.call(hand.exchange_actions.get_node("Exchange"))
	press.call(hand.cards_row.get_child(0))
	press.call(hand.stones_row.get_child(0))
	before = input.resources(arena)
	input.click(at,MOUSE_BUTTON_RIGHT)
	input.check.call(hand.exchange and input.resources(arena) == before,"right confirmation cannot cast during exchange")
	press.call(hand.exchange_actions.get_node("ConfirmExchange"))
	input.check.call(not hand.exchange and arena.state.redrawAvailableAt > arena.state.time,"redraw and cooldown")

	first = arena.state.hand[0]
	first.cardId = "deliberate"
	arena.state.stones[0].color = "blue"
	hand.refresh(true)
	press.call(hand.cards_row.get_child(0))
	input.click(at,MOUSE_BUTTON_RIGHT)
	input.check.call(arena.state.get("pendingDeliberation") != null and arena.toggle.disabled,"deliberation locks toggle")
	var choice: Button = hand.offers.get_node_or_null("Choice0")
	input.check.call(is_instance_valid(choice) and choice.has_focus(),"deliberation focuses the first choice")
	if is_instance_valid(choice):
		choice.release_focus()
	before = input.resources(arena)
	input.key(KEY_1)
	input.key(KEY_E)
	input.key(KEY_SPACE)
	input.click(at,MOUSE_BUTTON_RIGHT)
	input.check.call(arena.state.get("pendingDeliberation") != null and arena.state.status == "paused"
		and hand.selected == -1 and hand.page == 0 and input.resources(arena) == before,
		"candidate selection gates battle shortcuts and confirmation")
	if is_instance_valid(choice) and not choice.is_queued_for_deletion():
		choice.grab_focus()
		input.key(KEY_SPACE)
	input.check.call(arena.state.get("pendingDeliberation") == null and arena.state.status == "paused",
		"Space activates the focused candidate and keeps the previous pause")

	first = arena.state.hand[0]
	first.cardId = "intuition"
	arena.state.stones[0].color = "blue"
	hand.refresh(true)
	press.call(hand.cards_row.get_child(0))
	press.call(hand.actions.get_node("SelfPay"))
	input.check.call(hand.upcoming.visible and hand.upcoming.text.contains("下一張"),
		"intuition reveals next card with explicit self confirmation")

	first = arena.state.hand[0]
	first.cardId = "bear-trap"
	hand.refresh(true)
	press.call(hand.cards_row.get_child(0))
	await settle.call()
	var ground := input.field_at(arena,field.project(Vector2(-1,0)))
	var confirm: Button = hand.actions.get_node("ConfirmCast")
	await reveal_confirm(arena,confirm)
	input.touch(ground,true)
	input.swipe(ground,ground + Vector2(0,-32))
	input.swipe(ground + Vector2(0,-32),ground)
	input.touch(ground,false)
	input.check.call(not field._saved,"touch return after swipe leaves no saved cast target")
	before = input.resources(arena)
	click_confirm(arena,confirm)
	input.check.call(arena.state.traps.is_empty() and hand.selected == first.id and input.resources(arena) == before,
		"confirmation after a touch swipe does not cast")
	input.click(ground)
	input.check.call(arena.state.traps.is_empty() and hand.selected == first.id,"left field click does not place a trap")
	input.touch(ground,true)
	input.touch(ground,false)
	var saved: Dictionary = field._saved_target.duplicate()
	input.check.call(field._saved and not saved.is_empty() and arena.state.traps.is_empty(),
		"touch alone saves a ground target")
	input.preview_matches_core(arena,saved,true,"saved trap aim and payment validate")
	click_confirm(arena,confirm,true)
	input.check.call(arena.state.traps.size() == 1 and arena.state.traps[0].kind == "bear-trap"
		and field.point_of(arena.state.traps[0]).distance_to(field.point_of(saved)) < 0.001,
		"touch confirmation places the trap at the saved world point")

	arena.layout_host.ensure_module("cards")
	first = arena.state.hand[0]
	first.cardId = "spear"
	hand.refresh(true)
	press.call(hand.cards_row.get_child(0))
	await settle.call()
	var source: Button = hand.cards_row.get_child(0)
	var original := input.resources(arena)
	var from := input.center(source)
	input.move(from)
	input.button(from,MOUSE_BUTTON_LEFT,true,MOUSE_BUTTON_MASK_LEFT)
	input.move(ground,MOUSE_BUTTON_MASK_LEFT,ground-from)
	input.button(ground,MOUSE_BUTTON_LEFT,false)
	input.check.call(not input.host.gui_is_dragging() and arena.state.items.is_empty() and input.resources(arena) == original,
		"dragging a hand card onto the field cannot cast")
	if hand.selected != first.id:
		press.call(source)
	# A native GUI drag started elsewhere must still be cancelable.
	source.force_drag(first.id,Label.new())
	input.check.call(input.host.gui_is_dragging(),"native GUI drag active for the cancel regression")
	input.key(KEY_ESCAPE)
	input.check.call(not input.host.gui_is_dragging() and hand.selected == -1 and input.resources(arena) == original,
		"Escape cancels the native drag and aim without spending")
	input.click(ground,MOUSE_BUTTON_RIGHT)
	input.check.call(arena.state.items.is_empty() and input.resources(arena) == original,"confirmation after Escape cannot spend")
	press.call(source)
	input.move(ground)
	var target: Dictionary = field.preview.get("target", {})
	input.preview_matches_core(arena,target,true,"paused throw preview is valid")
	input.button(ground,MOUSE_BUTTON_RIGHT,true,MOUSE_BUTTON_MASK_RIGHT)
	var end := ground + Vector2(25,-16)
	input.move(end,MOUSE_BUTTON_MASK_RIGHT,end-ground)
	input.button(end,MOUSE_BUTTON_RIGHT,false)
	input.check.call(arena.state.items.size() == 1 and arena.recent.text.contains("長矛"),
		"right drag delivers exactly one paused spear with feedback")
	if arena.state.items.size() == 1 and target.has("x"):
		var item: Dictionary = arena.state.items[0]
		input.check.call(Vector2(item.toX,item.toY).distance_to(field.point_of(target)) < 0.001 and not item.landed,
			"paused delivery keeps the previewed landing point and stays in flight")
	else:
		input.check.call(false,"paused delivery exposes a single previewed item")

func reveal_confirm(arena, confirm: Button) -> void:
	arena.layout_host.ensure_module("effect")
	await settle.call()
	# The button sits inside the effect module scroll and the outer bottom dock scroll.
	var node := confirm.get_parent()
	while node is Control:
		if node is ScrollContainer:
			node.ensure_control_visible(confirm)
			await settle.call()
		node = node.get_parent()

func click_confirm(arena, confirm: Button, touch_confirmation: bool = false) -> void:
	var rect := confirm.get_global_rect()
	var visible := rect.intersection(input.host.get_visible_rect())
	var node := confirm.get_parent()
	while node is Control:
		if node.clip_contents:
			visible = visible.intersection(node.get_global_rect())
		node = node.get_parent()
	var pos := visible.get_center() if visible.has_area() else rect.get_center()
	input.move(pos)
	var hovered := input.host.gui_get_hovered_control()
	var signals: Array[String] = []
	var events: Array[String] = []
	var record_down := func(): signals.append("down")
	var record_up := func(): signals.append("up")
	var record_press := func(): signals.append("pressed")
	var record_event := func(event: InputEvent):
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			events.append("%s %s device=%s" % [event.get_class(),event.is_pressed(),event.device])
	confirm.button_down.connect(record_down)
	confirm.button_up.connect(record_up)
	confirm.pressed.connect(record_press)
	confirm.gui_input.connect(record_event)
	if touch_confirmation:
		input.touch(pos,true)
		input.touch(pos,false)
	else:
		input.click(pos)
	if is_instance_valid(confirm):
		confirm.button_down.disconnect(record_down)
		confirm.button_up.disconnect(record_up)
		confirm.pressed.disconnect(record_press)
		confirm.gui_input.disconnect(record_event)
	var delivered := signals.count("pressed") == 1 and "down" in signals and "up" in signals
	var label := "%s confirmation activates the visible button once" % ("touch" if touch_confirmation else "mouse")
	if not delivered or hovered != confirm or not visible.has_area():
		label += " (hover=%s rect=%s events=%s signals=%s saved=%s)" % [
			hovered,visible,events,signals,arena.field._saved_target]
	input.check.call(delivered and hovered == confirm and visible.has_area(),label)
