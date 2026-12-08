extends SceneTree
## Run from the project root with --headless --script res://tests/GodotUI/run.gd.
## Fixtures set up rare cards and terminal states; all player actions use the live UI.

var host: SubViewport
var game
var failures: Array[String] = []
var checks = 0
var frames = 0

func _initialize() -> void:
	run.call_deferred()

func _process(_delta: float) -> bool:
	frames += 1
	if frames > 1200:
		printerr("GodotUI timed out before completion")
		quit(1)
	return false

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("FAIL: ",label)

func press(button: BaseButton) -> void:
	if not is_instance_valid(button):
		check(false,"requested control was missing")
		return
	check(button.is_visible_in_tree() and not button.disabled,"operable "+str(button.get_path()))
	if button.is_visible_in_tree() and not button.disabled:
		button.button_down.emit()
		button.pressed.emit()

func find_button(parent: Node,caption: String) -> Button:
	for b in parent.find_children("*","Button",true,false):
		if b.text == caption:
			return b
	return null

func settle() -> void:
	for i in 5:
		await process_frame

func run() -> void:
	host = SubViewport.new()
	host.size = Vector2i(1280,800)
	root.add_child(host)
	game = load("res://scenes/main.tscn").instantiate()
	host.add_child(game)
	await settle()
	var arena = game.view
	check(game.mode == "arena" and arena.state.status == "ready","arena entry")
	test_viewport_input(arena)
	for width in [390,1280]:
		host.size = Vector2i(width,800)
		await settle()
		check(arena.workspace.vertical == (width == 390),"layout axis %d"%width)
		check(arena.field.size.x > 200 and arena.field.get_global_rect().end.x <= width,"field width %d"%width)
		check(arena.hand.cards_row.get_global_rect().end.x <= width,"hand width %d"%width)
		if width == 390:
			test_disclosures(arena)
	arena.seed_input.text = "42"
	press(arena.find_child("LoadSeed",true,false))
	check(arena.state.seed == 42,"seed input")
	var entry = arena.state.hand.duplicate(true)
	var first_stones = arena.state.stones.duplicate(true)
	var fighter_id = arena.state.fighters[1].id
	press(arena.roster.get_child(1))
	check(arena.selected_id == fighter_id and arena.state.supportedId != fighter_id,"inspect without supporting")
	press(arena.support)
	press(arena.speed_box.get_child(3))
	press(arena.toggle)
	check(arena.state.status == "running" and arena.state.supportedId == fighter_id,"start with selected supporter")
	press(arena.toggle)
	check(arena.state.status == "paused" and arena.state.speed == 2,"pause and speed")
	test_cards(arena)
	arena.state.status = "finished"
	arena.state.winnerId = fighter_id
	arena.refresh()
	press(arena.result_box.find_child("Retry",true,false))
	check(arena.state.status == "ready" and arena.state.time == 0,"retry ready")
	check(arena.state.hand == entry and arena.state.stones == first_stones,"seeded opening restored")
	check(arena.state.speed == 2 and arena.state.supportedId == fighter_id,"retry preserves speed and supporter")
	press(arena.toggle)
	arena.toggle.button_down.emit()
	arena.state.status = "finished"
	arena.refresh()
	arena.toggle.pressed.emit()
	check(arena.state.status == "finished" and arena.state.seed == 42,"old start gesture cannot restart after result")
	press(arena.toggle)
	check(arena.state.status == "running" and arena.state.seed == 43 and arena.state.supportedId != fighter_id and arena.state.speed == 2,"direct new game starts immediately")
	arena.state.status = "finished"
	arena.refresh()
	press(arena.result_box.find_child("Next",true,false))
	check(arena.state.seed == 44 and arena.state.status == "ready","result next prepares without starting")
	press(arena.find_child("Reset",true,false))
	check(arena.state.seed == 45 and arena.state.status == "ready","reset uses new seed")
	press(game.switch_button)
	await settle()
	var classic = game.view
	check(game.mode == "classic" and classic._state.units.size() == 6,"classic duel")
	press(classic.find_child("Speed200",true,false))
	press(find_button(classic,"四方混戰"))
	await settle()
	classic = game.view
	check(classic._state.units.size() == 12 and classic._state.speed == 2,"four-team reconfiguration")
	press(find_button(classic,"開始戰鬥"))
	check(classic._state.status == "running","classic start")
	var ally: Dictionary = classic._state.units[1]
	ally.hp = ally.maxHp - 20
	press(classic._board.get_node(str(ally.id)))
	check(classic._selected == ally.id,"classic board selects a piece")
	var influence = classic._state.influence
	press(classic.find_child("CheatButton",true,false))
	check(ally.hp == ally.maxHp and classic._state.influence < influence,"potion heals and spends influence")
	press(find_button(classic,"暫停戰鬥"))
	check(classic._state.status == "paused","classic pause")
	for width in [390,1280]:
		host.size = Vector2i(width,800)
		await settle()
		check(classic._body.vertical == (width == 390),"classic axis %d"%width)
		check(classic._board.get_global_rect().end.x <= width,"classic board width %d"%width)
	press(find_button(classic,"雙方對戰"))
	check(game.view._state.units.size() == 6,"return to duel")
	press(game.switch_button)
	check(game.mode == "arena" and game.view.state.status == "ready","return to arena")
	test_motion_preference()
	print("GodotUI: %d checks, %d failures"%[checks,failures.size()])
	quit(0 if failures.is_empty() else 1)

func test_cards(arena) -> void:
	var hand = arena.hand
	var first: Dictionary = arena.state.hand[0]
	first.cardId = "lightning"
	arena.state.stones[0].color = "red"
	hand.refresh(true)
	press(hand.cards_row.get_child(0))
	check(hand.selected == first.id and hand.stones.size() == 1,"card selection and automatic payment")
	var stone_id = hand.stones[0]
	press(hand.stones_row.get_node("Stone%d"%stone_id))
	check(hand.stones.is_empty(),"deselect payment")
	var victim: Dictionary = arena.state.fighters[2]
	var hp = victim.hp
	var count = arena.state.stones.size()
	press(arena.roster.get_child(2))
	check(victim.hp == hp and arena.state.stones.size() == count,"invalid payment does not spend")
	press(hand.actions.get_node("AutoPay"))
	press(arena.roster.get_child(2))
	check(victim.hp < hp and first not in arena.state.hand,"paused targeted spell resolves")
	check(arena.state.stones.size() == count+1,"one spent and two drawn")
	press(hand.exchange_actions.get_node("Exchange"))
	press(hand.cards_row.get_child(0))
	press(hand.stones_row.get_child(0))
	press(hand.exchange_actions.get_node("ConfirmExchange"))
	check(not hand.exchange and arena.state.redrawAvailableAt > arena.state.time,"redraw and cooldown")
	first = arena.state.hand[0]
	first.cardId = "deliberate"
	arena.state.stones[0].color = "blue"
	hand.refresh(true)
	press(hand.cards_row.get_child(0))
	press(hand.actions.get_node("SelfPay"))
	check(arena.state.get("pendingDeliberation") != null and arena.toggle.disabled,"deliberation locks toggle")
	press(hand.offers.get_node("Choice0"))
	check(arena.state.get("pendingDeliberation") == null and arena.state.status == "paused","choice keeps previous pause")
	first = arena.state.hand[0]
	first.cardId = "intuition"
	arena.state.stones[0].color = "blue"
	hand.refresh(true)
	press(hand.cards_row.get_child(0))
	press(hand.actions.get_node("SelfPay"))
	check(hand.upcoming.visible and hand.upcoming.text.contains("下一張"),"intuition reveals next card")
	first = arena.state.hand[0]
	first.cardId = "bear-trap"
	hand.refresh(true)
	press(hand.cards_row.get_child(0))
	var pos: Vector2 = arena.field.project(Vector2.ZERO)
	var touch = InputEventScreenTouch.new()
	touch.position = pos
	touch.index = 0
	touch.pressed = true
	arena.field._gui_input(touch)
	var swipe = InputEventScreenDrag.new()
	swipe.index = 0
	swipe.position = pos + Vector2(0,32)
	arena.field._gui_input(swipe)
	touch.pressed = false
	arena.field._gui_input(touch)
	check(arena.state.traps.is_empty() and hand.selected == first.id,"touch scroll cancels cast even when finger returns to start")
	for down in [true,false]:
		var mouse = InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = pos
		mouse.pressed = down
		arena.field._gui_input(mouse)
	check(arena.state.traps.size() == 1 and arena.state.traps[0].kind == "bear-trap","field tap places selected trap")
	first = arena.state.hand[0]
	first.cardId = "spear"
	hand.refresh(true)
	var source: Button = hand.cards_row.get_child(0)
	var original_stones = arena.state.stones.duplicate(true)
	source.emit_signal("drag_started",first.id)
	source.force_drag(first.id,Label.new())
	check(host.gui_is_dragging(),"native card drag active")
	var cancel_key = InputEventKey.new()
	cancel_key.keycode = KEY_ESCAPE
	cancel_key.pressed = true
	host.push_input(cancel_key,true)
	check(not host.gui_is_dragging() and hand.selected == -1,"Escape ends native drag")
	arena.field._drop_data(pos,first.id)
	check(arena.state.items.is_empty() and arena.state.stones == original_stones,"release after Escape does not spend")
	source.emit_signal("drag_started",first.id)
	check(arena.field._can_drop_data(pos,first.id),"field accepts hand-card drag")
	arena.field._drop_data(pos,first.id)
	check(arena.state.items.size() == 1 and arena.recent.text.contains("長矛"),"drop creates paused delivery with feedback")

func test_disclosures(arena) -> void:
	for panels in [arena.panels,arena.hand.panels]:
		for id in panels.sections:
			var section = panels.sections[id]
			var body: Control = section.contents[0]
			check(not body.visible,"initially folded "+id)
			press(section.toggle)
			check(body.visible,"open "+id)
			press(section.toggle)
			check(not body.visible,"close "+id)
	press(arena.change_support)
	check(arena.roster.visible and arena.detail.is_visible_in_tree(),"support action opens roster and details")

func click_at(pos: Vector2) -> void:
	var motion = InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	host.push_input(motion,true)
	for down in [true,false]:
		var mouse = InputEventMouseButton.new()
		mouse.position = pos
		mouse.global_position = pos
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		mouse.pressed = down
		host.push_input(mouse,true)

func test_viewport_input(arena) -> void:
	# Enter once; all four clicks happen within this standalone SubViewport.
	host.notify_mouse_entered()
	var button: Button = arena.toggle
	var button_center = button.get_global_transform_with_canvas() * (button.size * 0.5)
	click_at(button_center)
	check(arena.state.status == "running","viewport hit-test starts battle")
	click_at(button_center)
	check(arena.state.status == "paused","viewport hit-test pauses battle")
	var fighter: Dictionary = arena.state.fighters[2]
	var local: Vector2 = arena.field.body_rect(fighter).get_center()
	var at: Vector2 = arena.field.get_global_transform_with_canvas() * local
	click_at(at)
	check(arena.selected_id == fighter.id,"viewport hit-test selects projected fighter through field panel")
	var reset: Button = arena.find_child("Reset",true,false)
	click_at(reset.get_global_transform_with_canvas() * (reset.size * 0.5))
	check(arena.state.status == "ready","viewport reset returns to setup")

func test_motion_preference() -> void:
	for reduced: bool in [true,false]:
		var classic = preload("res://src/Godot/Classic/classic_view.gd").new()
		classic.motion_preference = func(): return reduced
		host.add_child(classic)
		var toggle: CheckButton = classic.find_child("ReducedMotion",true,false)
		check(toggle.button_pressed == reduced and classic._board._motion_reduced == reduced,"system motion preference initializes switch and board")
		toggle.button_pressed = not reduced
		check(classic._board._motion_reduced != reduced,"manual motion setting overrides initial preference")
		host.remove_child(classic)
		classic.queue_free()
