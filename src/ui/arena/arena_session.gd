extends RefCounted

const EngineScript = preload("res://src/sim/arena/engine.gd")
const MatchSetup = preload("res://src/ui/arena/pregame/arena_match_setup.gd")
const TEXT = preload("res://src/ui/arena/arena_text.gd")
const BALANCE_PATH = "res://data/arena-balance.json"
var engine
var state: Dictionary
var selected_id: String
var round_number = 1
var refresh_time = 0.0
var status_before_press = ""
var _view

func setup(view) -> void:
	_view = view
	engine = EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH))

func start_round(seed_value: int, supported: String = "", speed: float = 1.0) -> void:
	var solo: Dictionary = engine.create_arena(seed_value)
	if not supported.is_empty() and not TEXT.fighter(solo, supported).is_empty():
		engine.set_supported(solo, supported)
	engine.set_speed(solo, speed)
	install_round(solo)
	_view.match_setup.use_solo()

func install_round(ready_state: Dictionary) -> void:
	state = ready_state
	selected_id = state.supportedId
	_view.field.clear_interaction()
	_view.hand.bind(engine,state)
	_view.feedback.text = "選一位鬥士支持，然後開始混戰。"
	_view.Hud.rebuild_roster(_view)
	_view.refresh()

func open_pregame() -> void:
	_view.match_setup.open(state.seed)

func reset_round(retry: bool = false) -> void:
	var seed_value: int = state.seed
	if retry:
		_view.match_setup.open(seed_value, true)
		return
	seed_value = -MatchSetup.MAX_EXACT_SEED if seed_value >= MatchSetup.MAX_EXACT_SEED else seed_value + 1
	_view.match_setup.open(seed_value, false, state.fighters[0].id)

func _start_pressed() -> void:
	if status_before_press != "" and status_before_press != state.status:
		status_before_press = ""
		return
	status_before_press = ""
	toggle_battle()

func toggle_battle() -> void:
	if _view.pregame_open():
		return
	if state.get("pendingDeliberation"):
		return
	if state.status == "ready":
		open_pregame()
	elif state.status == "finished":
		reset_round(false)
	else:
		_toggle_active_round()

func begin_round() -> void:
	if state.status == "ready" and not _view.pregame_open():
		_toggle_active_round()

func _toggle_active_round() -> void:
	engine.toggle_arena(state)
	_view.feedback.text = "戰鬥暫停，仍可出牌。" if state.status == "paused" else "選牌後瞄準，右鍵確認施放。"
	_view.refresh()

func set_speed(speed: float) -> void:
	engine.set_speed(state, speed)
	_view.refresh()

func pause_on_focus_loss() -> void:
	if _view.pregame_open():
		return
	if state.get("pendingDeliberation"):
		engine.keep_deliberation_paused(state)
	if state.status == "running":
		engine.toggle_arena(state)
	_view.refresh()

func support_selected() -> void:
	if state.status == "ready":
		_view.match_setup.open(state.seed, false, selected_id)

func select_fighter(id: String) -> void:
	selected_id = id
	_view.refresh()

func inspect_target(target: Dictionary) -> void:
	select_fighter(str(target.get("fighterId", "")))

func aim_at(target: Dictionary) -> void:
	if _view.controls and _view.controls.blocked():
		return
	if _view.hand.exchange or state.get("pendingDeliberation"):
		return
	_view.hand.play(target)
	_view.refresh()

func tick(delta: float) -> void:
	if state.is_empty() or _view.pregame_open():
		return
	if state.status == "running":
		engine.advance_arena(state,minf(delta,0.1))
		if state.status == "finished":
			_view.hand.clear_choice()
			_view.feedback.text = "本場已結束。查看戰果，或準備下一場。"
			_view.refresh()
			return
		_view.field.present(engine,state,selected_id,field_card())
	refresh_time += delta
	if refresh_time >= 0.1:
		refresh_time = 0
		_view.refresh()

func field_card() -> Dictionary:
	var c = _view.hand.card()
	if _view.hand.exchange or state.status == "finished" or state.get("pendingDeliberation"):
		return {}
	return c
