extends SceneTree
## Exercises the product's default arena entry with real viewport input.

const Route = preload("res://tests/GodotUI/integration_controls.gd")

var host: SubViewport
var input: Route
var game: Node
var checks := 0
var failures := 0
var frames := 0

func _initialize() -> void:
	run.call_deferred()

func _process(_delta: float) -> bool:
	frames += 1
	if frames > 1200:
		printerr("Pregame UI timed out before completion")
		quit(1)
	return false

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL pregame: ",label)

func settle() -> void:
	for frame in 5:
		await process_frame

func mount() -> void:
	host = SubViewport.new()
	host.size = Vector2i(1280,720)
	host.gui_embed_subwindows = true
	root.add_child(host)
	host.notify_mouse_entered()
	input = Route.new(host,check)
	game = load("res://scenes/main.tscn").instantiate()
	host.add_child(game)
	await settle()

func finish() -> void:
	input.check = Callable()
	input.host = null
	input = null
	host.queue_free()
	await process_frame
	await process_frame
	host = null
	game = null
	print("Pregame UI: %d checks, %d failures" % [checks,failures])
	quit(1 if failures > 0 or checks == 0 else 0)

func click(control: Control, label: String) -> void:
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		check(false,label + " is visible")
		return
	var viewport: Viewport = control.get_viewport()
	var local: Vector2 = input.center(control)
	var at := local
	var bounds := host.get_visible_rect()
	var window := viewport as Window
	if window != null:
		# The embedder hit-tests the child window and converts host coordinates.
		bounds = Rect2(Vector2(window.position),Vector2(window.size))
		at += bounds.position
	if not host.get_visible_rect().has_point(at) or not bounds.has_point(at):
		check(false,"%s is outside the embedded input bounds (local=%s host=%s bounds=%s)" % [
			label,local,at,bounds])
		return
	input.move(at)
	var hovered := viewport.gui_get_hovered_control()
	check(hovered == control,"%s receives viewport input (local=%s host=%s bounds=%s hover=%s)" % [
		label,local,at,bounds,hovered])
	input.button(at,MOUSE_BUTTON_LEFT,true,MOUSE_BUTTON_MASK_LEFT)
	input.button(at,MOUSE_BUTTON_LEFT,false)

func type_digits(control: LineEdit, digits: String, label: String) -> void:
	await settle()
	click(control,label)
	var select_all := input.key_event(KEY_A)
	select_all.ctrl_pressed = true
	host.push_input(select_all,true)
	var release := input.key_event(KEY_A,false)
	release.ctrl_pressed = true
	host.push_input(release,true)
	for digit in digits:
		var code := OS.find_keycode_from_string(digit)
		input.key(code,false,digit.unicode_at(0))
	check(control.text == digits,label + " receives typed digits")

func round_snapshot(arena) -> Dictionary:
	var state: Dictionary = arena.state
	return state.duplicate(true)

func assert_live(arena, seed: int, count: int, label: String) -> void:
	var state: Dictionary = arena.state
	var opponents: Array = state.get("opponents",[])
	check(state.status == "running" and state.seed == seed and opponents.size() == count,label)

func prepare_result(arena) -> void:
	# The outcome is a fixture. Retry and Next still use the live result buttons.
	arena.state.status = "finished"
	arena.state.winnerId = arena.state.supportedId
	arena.refresh()
	await settle()

func choose_option(control: OptionButton, index: int, label: String) -> void:
	click(control,label)
	await settle()
	var popup := control.get_popup()
	check(popup.visible,label + " opens its choices")
	if not popup.visible:
		return
	for step in control.item_count + 1:
		var focused := popup.get_focused_item()
		if focused == index:
			break
		input.key(KEY_DOWN if focused < index else KEY_UP)
	if popup.get_focused_item() != index:
		check(false,label + " keyboard navigation reaches the requested choice")
		input.key(KEY_ESCAPE)
		return
	input.key(KEY_ENTER)
	check(control.selected == index and not popup.visible,label + " accepts the requested choice")

func keep_synthetic_settings_local(arena) -> void:
	arena.controls.config.reset_defaults()
	var directory := "user://godot-ui-tests"
	check(DirAccess.make_dir_recursive_absolute(directory) == OK,"test layout directory is available")
	arena.layout_host.save_path = directory + "/pregame-layout.cfg"
	arena.layout_host.reset_layout()

func run() -> void:
	if "--self-test-failure" in OS.get_cmdline_user_args():
		check(false,"intentional failure to verify exit status")
		quit(1)
		return
	await mount()
	var arena = game.get("view")
	keep_synthetic_settings_local(arena)
	await settle()
	var pregame = arena.find_child("Pregame",true,false)
	check(pregame is Window,"default arena exposes the pregame window")
	if not pregame is Window:
		await finish()
		return

	check(pregame.visible and arena.state.status == "ready","product entry prepares a match before starting")
	check(pregame.opponent_count.value == 3,"product defaults to three opponents")
	var default_seed: int = pregame.seed_input.text.to_int()
	click(pregame.start_button,"default pregame Start")
	assert_live(arena,default_seed,3,"default Start launches a battle with three opponents")
	check(not pregame.visible,"starting closes the pregame window")
	if failures > 0:
		await finish()
		return
	await settle()
	await test_running_cancel(arena,pregame)
	if failures > 0:
		await finish()
		return
	click(arena.toggle,"Pause")
	check(arena.state.status == "paused","battle pauses through viewport input")
	if failures == 0:
		await settle()
		await test_cancel_and_restart(arena,pregame)
	if failures == 0:
		await test_results(arena,pregame)
	if failures == 0:
		await test_open_window_resize(arena,pregame)
	await finish()

func test_running_cancel(arena, pregame) -> void:
	input.key(KEY_1)
	var selected: int = arena.hand.selected
	var live: Dictionary = arena.state
	var before: Dictionary = round_snapshot(arena)
	var round_number: int = arena.round_number
	var editing: bool = arena.layout_host.is_editing()
	click(arena.find_child("Reset",true,false),"running battle Reset")
	check(pregame.visible and live.status == "running",
		"opening preparation stops simulation without changing the running phase")
	if failures > 0:
		return

	await settle()
	for letter in "1234QE":
		input.key(OS.find_keycode_from_string(letter),false,letter.unicode_at(0))
	input.key(KEY_SPACE)
	input.key(KEY_F2)
	var field: Control = arena.field
	var exposed_field: Vector2 = field.get_global_rect().position + Vector2(20,20)
	input.click(exposed_field,MOUSE_BUTTON_RIGHT)
	await settle()
	check(pregame.visible and is_same(arena.state,live) and live == before
		and arena.round_number == round_number and selected >= 0 and arena.hand.selected == selected
		and arena.layout_host.is_editing() == editing,
		"open preparation blocks battle inputs and freezes time, fighters and resources")

	click(pregame.cancel_button,"Cancel during a running battle")
	check(not pregame.visible and is_same(arena.state,live) and live == before and live.status == "running",
		"Cancel closes the draft with the exact same running state and time")
	var close_time: float = live.time
	# A fixed simulation step may span more than one rendered frame.
	for frame in 12:
		await process_frame
		if live.time > close_time:
			break
	check(is_same(arena.state,live) and live.status == "running" and live.time > close_time,
		"the original battle resumes advancing on subsequent frames")

func test_cancel_and_restart(arena, pregame) -> void:
	var live: Dictionary = arena.state
	var before := round_snapshot(arena)
	var previous_number: int = arena.round_number
	var reset: Button = arena.find_child("Reset",true,false)
	click(reset,"in-battle Reset")
	await settle()
	check(pregame.visible and is_same(arena.state,live),"Reset opens a draft over the existing round")
	if failures > 0:
		return
	await edit_draft(pregame,"62031",1,0,0)
	check(arena.state == before and arena.round_number == previous_number,
		"editing the draft leaves the live state and round number intact")
	click(pregame.cancel_button,"pregame Cancel")
	await settle()
	check(not pregame.visible and is_same(arena.state,live) and arena.state == before
		and arena.round_number == previous_number,
		"Cancel preserves the same paused round, resources and seed")
	if failures > 0:
		return

	click(reset,"Reset after Cancel")
	await settle()
	check(pregame.visible and pregame.opponent_count.value == 3
		and pregame.seed_input.text != "62031","reopening does not retain a canceled draft")
	if failures > 0:
		return
	var supporter_index: int = (pregame.supporter.selected + 1) % pregame.supporter.item_count
	await edit_draft(pregame,"62032",supporter_index,6,2)
	var selected_supporter: String = pregame.supporter.get_item_metadata(supporter_index)
	click(pregame.start_button,"restart pregame Start")
	assert_live(arena,62032,6,"Restart commits the edited seed and opponent count")
	check(not is_same(arena.state,live) and arena.state.supportedId == selected_supporter
		and arena.state.get("difficulty") == "hard" and arena.round_number == previous_number + 1,
		"Restart commits the chosen supporter and difficulty in exactly one new round")
	await settle()

func test_results(arena, pregame) -> void:
	await prepare_result(arena)
	var previous: Dictionary = arena.state
	var seed: int = previous.seed
	var count: int = previous.get("opponents",[]).size()
	click(arena.result_box.find_child("Retry",true,false),"result Retry")
	await settle()
	check(pregame.visible and is_same(arena.state,previous)
		and pregame.seed_input.text.to_int() == seed and pregame.opponent_count.value == count
		and pregame.draft_options().supportedId == previous.supportedId
		and pregame.draft_options().difficulty == "hard",
		"Retry opens preparation with the last committed seed, supporter, count and difficulty")
	click(pregame.start_button,"retry pregame Start")
	assert_live(arena,seed,count,"Retry starts only after its pregame confirmation")
	if failures > 0:
		return
	await prepare_result(arena)
	var next_seed: int = arena.state.seed + 1
	click(arena.result_box.find_child("Next",true,false),"result Next")
	await settle()
	var first_supporter: String = arena.state.fighters[0].id
	check(pregame.visible and arena.state.status == "finished" and pregame.seed_input.text.to_int() == next_seed
		and pregame.draft_options().supportedId == first_supporter,
		"Next prepares the next seed with fighter zero and retains the result until confirmation")
	await set_count(pregame,0)
	var preview_title: Label = pregame.find_child("PreviewTitle",true,false)
	check(is_instance_valid(preview_title) and not preview_title.is_visible_in_tree()
		and not pregame.opponent_preview.is_visible_in_tree(),
		"a zero-opponent draft hides the opponent preview title and list")
	click(pregame.start_button,"next pregame Start")
	assert_live(arena,next_seed,0,"Next can explicitly launch a zero-opponent round after confirmation")

func test_open_window_resize(arena, pregame) -> void:
	var reset: Button = arena.find_child("Reset",true,false)
	var live: Dictionary = arena.state
	click(reset,"Reset before resizing the pregame host")
	await settle()
	check(pregame.visible,"pregame is open before resizing")
	if failures > 0:
		return
	host.size = Vector2i(390,844)
	await settle()
	var bounds := Rect2(Vector2(pregame.position),Vector2(pregame.size))
	var start: Button = pregame.start_button
	var cancel: Button = pregame.cancel_button
	check(host.get_visible_rect().encloses(bounds) and start.is_visible_in_tree()
		and cancel.is_visible_in_tree() and bounds.encloses(
			Rect2(bounds.position + start.get_global_rect().position,start.get_global_rect().size))
		and bounds.encloses(Rect2(bounds.position + cancel.get_global_rect().position,cancel.get_global_rect().size)),
		"resizing with pregame open keeps both actions fully visible at 390 × 844")
	click(cancel,"390 × 844 pregame Cancel")
	check(not pregame.visible and is_same(arena.state,live),"Cancel at 390 × 844 keeps the live round")
	if failures > 0:
		return
	await settle()
	click(reset,"390 × 844 Reset")
	await settle()
	var next_seed: int = pregame.seed_input.text.to_int()
	var count: int = int(pregame.opponent_count.value)
	click(start,"390 × 844 pregame Start")
	assert_live(arena,next_seed,count,"Start at 390 × 844 launches the prepared round")

func reveal(control: Control) -> void:
	var node := control.get_parent()
	while node is Control:
		if node is ScrollContainer:
			node.ensure_control_visible(control)
			await settle()
		node = node.get_parent()

func edit_draft(pregame, seed: String, supporter_index: int, count: int, difficulty_index: int) -> void:
	await reveal(pregame.supporter)
	await choose_option(pregame.supporter,supporter_index,"supporter")
	await reveal(pregame.seed_input)
	await type_digits(pregame.seed_input,seed,"seed field")
	# The difficulty control is disabled once the draft has no opponents.
	await reveal(pregame.difficulty)
	await choose_option(pregame.difficulty,difficulty_index,"difficulty")
	await set_count(pregame,count)

func set_count(pregame, count: int) -> void:
	var count_input: LineEdit = pregame.opponent_count.get_line_edit()
	await reveal(count_input)
	await type_digits(count_input,str(count),"opponent count field")
	input.key(KEY_ENTER)
	await settle()
	check(pregame.opponent_count.value == count,"opponent count commits through the spin box")
