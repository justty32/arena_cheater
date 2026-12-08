extends SceneTree
## Run from the project root with --headless --script res://tests/GodotUI/run.gd.
## Fixtures set up rare cards and terminal states; all player actions use the live UI.

const Integration = preload("res://tests/GodotUI/integration_controls.gd")
const CardCases = preload("res://tests/GodotUI/integration_cards.gd")

var host: SubViewport
var input: Integration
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
	host.size = Vector2i(1280,720)
	input = Integration.new(host, check)
	host.gui_embed_subwindows = true
	root.add_child(host)
	game = load("res://scenes/main.tscn").instantiate()
	host.add_child(game)
	await settle()
	var arena = game.view
	check(game.mode == "arena" and arena.state.status == "ready","arena entry")
	arena.controls.config.reset_defaults()
	var layout_dir := "user://godot-ui-tests"
	var directory_error := DirAccess.make_dir_recursive_absolute(layout_dir)
	check(directory_error == OK, "isolated layout directory is available")
	arena.layout_host.save_path = layout_dir + "/arena-layout.cfg"
	arena.layout_host.reset_layout()
	for size: Vector2i in [Vector2i(390,844), Vector2i(1280,720), Vector2i(1920,1080), Vector2i(2560,1080)]:
		host.size = size
		await settle()
		test_layout_bounds(arena, size)
	host.size = Vector2i(1280,720)
	await settle()
	await test_viewport_input(arena)
	await test_layout_interaction(arena)
	input.keyboard(arena)
	await input.settings_capture(arena)
	# Freeze the original card and indicator fixtures at an explicit solo opening.
	arena.start_round(42)
	var entry: Array = arena.state.hand.duplicate(true)
	var first_stones: Array = arena.state.stones.duplicate(true)
	var fighter_id: String = arena.state.fighters[1].id
	arena.layout_host.ensure_module("roster")
	press(arena.roster.get_child(1))
	check(arena.selected_id == fighter_id and arena.state.supportedId != fighter_id,"inspect without supporting")
	press(arena.speed_box.get_child(3))
	press(arena.toggle)
	var pregame = arena.find_child("Pregame",true,false)
	if is_instance_valid(pregame) and pregame.visible:
		pregame.seed_input.text = "42"
		pregame.opponent_count.value = 0
		pregame.supporter.select(1)
		press(pregame.start_button)
	check(arena.state.status == "running" and arena.state.seed == 42 and arena.state.supportedId == fighter_id
		and arena.state.get("opponents",[]).is_empty(),"start the solo fixture with selected supporter")
	check(arena.state.hand == entry and arena.state.stones == first_stones,"solo retains the seeded opening")
	press(arena.toggle)
	check(arena.state.status == "paused" and arena.state.speed == 2,"pause and speed")
	var card_cases := CardCases.new(input, press, settle)
	await card_cases.run(arena)
	card_cases = null
	arena.state.status = "finished"
	arena.state.winnerId = fighter_id
	arena.refresh()
	press(arena.result_box.find_child("Retry",true,false))
	check(pregame.visible and arena.state.status == "finished","retry opens preparation before replacing the round")
	var previous_light: float = arena.field._wizards.player_light
	press(pregame.start_button)
	check(arena.state.status == "running" and arena.state.time == 0 and arena.state.seed == 42,"retry starts the same seed")
	check(previous_light > 0.0 and is_zero_approx(arena.field._wizards.player_light),
		"retry clears the active staff flash from the previous round's throw")
	check(arena.state.hand == entry and arena.state.stones == first_stones,"retry restores the seeded opening")
	check(arena.state.speed == 2 and arena.state.supportedId == fighter_id
		and arena.state.get("opponents",[]).is_empty(),"retry preserves speed, supporter and solo mode")
	arena.toggle.button_down.emit()
	arena.state.status = "finished"
	arena.refresh()
	arena.toggle.pressed.emit()
	check(not pregame.visible and arena.state.status == "finished" and arena.state.seed == 42,
		"old start gesture cannot open preparation after result")
	press(arena.toggle)
	check(pregame.visible and arena.state.status == "finished","result start opens preparation without direct start")
	press(pregame.cancel_button)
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
	await settle()
	input.check = Callable()
	input.host = null
	input = null
	host.queue_free()
	await process_frame
	await process_frame
	game = null
	host = null
	print("GodotUI: %d checks, %d failures"%[checks,failures.size()])
	quit(0 if failures.is_empty() else 1)

func test_layout_bounds(arena, size: Vector2i) -> void:
	var bounds := Rect2(Vector2.ZERO,Vector2(size))
	var field_rect: Rect2 = arena.field.get_global_rect()
	check(field_rect.size.x > 200 and bounds.has_point(field_rect.get_center()),"usable field at %s" % size)
	check(bounds.has_point(input.center(arena.toggle)),"battle command reachable at %s" % size)
	var bottom = arena.layout_host.get_node("Panels/bottom")
	var side = arena.layout_host.get_node("Panels/side")
	check(bounds.has_point(input.center(bottom.collapse_button))
		and bounds.has_point(input.center(side.collapse_button)),"dock controls reachable at %s" % size)

func test_layout_interaction(arena) -> void:
	var layout = arena.layout_host
	var bottom = layout.get_node("Panels/bottom")
	var side = layout.get_node("Panels/side")
	for dock in [bottom,side]:
		var old_height: float = dock.size.y
		input.click(input.center(dock.collapse_button))
		await settle()
		check(not dock.scroll.visible and dock.size.y < old_height,"floating dock folds " + str(dock.name))
		input.click(input.center(dock.collapse_button))
		await settle()
		check(dock.scroll.visible and is_equal_approx(dock.size.y,old_height),"floating dock restores size " + str(dock.name))

	for id in ["roster","inspector","log","effect","payment","exchange"]:
		var panel = layout.find_child(id, true, false)
		layout.ensure_module(id)
		press(panel.collapse_button)
		check(not panel.scroll.visible,"module folds " + id)
		press(panel.collapse_button)
		check(panel.scroll.visible,"module restores content " + id)

	input.click(input.center(side.collapse_button))
	await settle()
	check(not arena.roster.is_visible_in_tree() and not arena.detail.is_visible_in_tree(),
		"folded information dock hides its modules")
	layout.ensure_module("roster")
	layout.ensure_module("inspector")
	await settle()
	check(arena.roster.is_visible_in_tree() and arena.detail.is_visible_in_tree(),
		"revealing roster and inspector restores the information dock")

	input.click(input.center(arena.controls.edit_button))
	await settle()
	check(layout.is_editing() and bottom.grip.visible,"editing exposes layout resize handles")
	var original: Vector2 = bottom.position
	var original_pan: Vector2 = arena.field.pan_offset
	var start := input.center(bottom.title_handle)
	var finish := start + Vector2(30,-65)
	input.move(start)
	input.button(start,MOUSE_BUTTON_LEFT,true,MOUSE_BUTTON_MASK_LEFT)
	input.move(finish,MOUSE_BUTTON_MASK_LEFT,finish-start)
	input.button(finish,MOUSE_BUTTON_LEFT,false)
	await settle()
	check(bottom.position.distance_to(original) > 20 and arena.field.pan_offset == original_pan,
		"title drag moves the floating dock without panning the field")
	input.click(input.center(arena.controls.edit_button))
	check(not layout.is_editing() and not bottom.grip.visible,"leaving edit mode locks layout handles")
	layout.reset_layout()
	await settle()
	check(bottom.position.distance_to(original) < 1.0,"layout reset restores the default dock position")

func test_viewport_input(arena) -> void:
	host.notify_mouse_entered()
	var pregame = arena.find_child("Pregame",true,false)
	check(is_instance_valid(pregame),"main arena exposes preparation")
	if not is_instance_valid(pregame):
		return
	if pregame.visible:
		press(pregame.cancel_button)
		await settle()
	input.click(input.center(arena.toggle))
	check(pregame.visible and arena.state.status == "ready","viewport opens preparation")
	press(pregame.start_button)
	check(arena.state.status == "running","preparation confirmation starts battle")
	await settle()
	input.click(input.center(arena.toggle))
	check(arena.state.status == "paused","viewport hit-test pauses battle")
	var fighter: Dictionary = arena.state.fighters[2]
	fighter.x = -2.0
	fighter.y = -0.5
	arena.refresh()
	input.click(input.fighter_at(arena,fighter))
	check(arena.selected_id == fighter.id,"viewport hit-test selects projected fighter through field panel")
	var reset: Button = arena.find_child("Reset",true,false)
	input.click(input.center(reset))
	check(pregame.visible and arena.state.status == "paused","viewport reset opens a draft over the paused match")
	press(pregame.cancel_button)
	await settle()

func test_motion_preference() -> void:
	for reduced: bool in [true,false]:
		var classic = preload("res://src/Godot/Classic/classic_view.gd").new()
		classic.motion_preference = func(): return reduced
		host.add_child(classic)
		var toggle: CheckButton = classic.find_child("ReducedMotion",true,false)
		check(toggle.button_pressed == reduced and classic._board._motion_reduced == reduced,
			"system motion preference initializes switch and board")
		toggle.button_pressed = not reduced
		check(classic._board._motion_reduced != reduced,"manual motion setting overrides initial preference")
		host.remove_child(classic)
		classic.queue_free()
