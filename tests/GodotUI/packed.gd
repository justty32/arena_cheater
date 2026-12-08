extends SceneTree
## External verifier: run with --main-pack from a directory with no game sources.

var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL packed: ", label)

func _run() -> void:
	var scene = load("res://scenes/main.tscn")
	if scene == null:
		check(false, "main scene loads from pack")
		quit(1)
		return
	var game = scene.instantiate()
	root.add_child(game)
	await process_frame
	var arena = game.view
	var pregame = arena.find_child("Pregame",true,false)
	if not pregame is Window:
		check(false,"arena pregame loads from pack")
		game.free()
		quit(1)
		return
	if not pregame.visible:
		arena.toggle.pressed.emit()
	check(pregame.visible and arena.state.status == "ready","arena opens pregame before starting")
	pregame.start_button.pressed.emit()
	arena.set_process(false)
	check(arena.state.status == "running" and arena.state.get("opponents",[]).size() == 3,
		"arena confirmation starts with three default opponents")
	arena.engine.advance_arena(arena.state, 350.0)
	arena.refresh()
	check(arena.state.status == "finished" and arena.result_box.visible, "arena settlement")
	game.switch_button.pressed.emit()
	await process_frame
	var classic = game.view
	classic._start.pressed.emit()
	classic.set_process(false)
	check(classic._state.status == "running", "classic start signal")
	classic._engine.advance_battle(classic._state, 200.0)
	classic._refresh()
	check(classic._state.status == "finished", "classic settlement")
	game.free()
	print("Packed flows: 2 modes, %d failures" % failures)
	quit(0 if failures == 0 else 1)
