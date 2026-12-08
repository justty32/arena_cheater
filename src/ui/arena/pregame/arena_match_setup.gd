extends Node
## Owns the draft and only installs a configured ready state on confirmation.

const PregamePanel = preload("pregame_panel.gd")
const TEXT = preload("res://src/ui/arena/arena_text.gd")
const MAX_EXACT_SEED := 9007199254740991

var _view
var _panel: PregamePanel
var _candidate: Dictionary = {}
var _options := {"opponentCount": 3, "difficulty": "normal"}
var _retry := false
var _begun := false
var _initial_open_pending := true


func install(view: Control) -> PregamePanel:
	_view = view
	_panel = PregamePanel.new()
	_view.add_child(_panel)
	_panel.draft_changed.connect(_preview)
	_panel.start_requested.connect(_commit)
	_panel.visibility_changed.connect(_visibility_changed)
	return _panel


func open_initial() -> void:
	if _initial_open_pending:
		open(_view.state.seed)


func open(seed_value: int, retry: bool = false, supported_id: String = "") -> void:
	_initial_open_pending = false
	if _panel.visible:
		return
	_retry = retry
	var options := _options.duplicate()
	options.supportedId = _view.state.supportedId if supported_id.is_empty() else supported_id
	_panel.open(seed_value, _view.state.fighters, options)


func use_solo() -> void:
	_initial_open_pending = false
	_options = {"opponentCount": 0, "difficulty": "normal"}
	_panel.hide()


func _visibility_changed() -> void:
	if not _panel.visible:
		_candidate = {}
		if _view.get_viewport().gui_get_focus_owner() == null:
			_view.toggle.grab_focus()
	else:
		_view.layout_host.cancel_gesture()
	_view.field.clear_interaction()
	_view.refresh()


func _preview() -> void:
	_candidate = {}
	var options := _panel.draft_options()
	var seed_text := _panel.seed_input.text.strip_edges()
	if not seed_text.is_valid_int() or seed_text.trim_prefix("+").trim_prefix("-").lstrip("0").length() > 16:
		_panel.present("", "", "請輸入可精確表示的整數 seed。")
		return
	var seed_value := seed_text.to_int()
	if seed_value < -MAX_EXACT_SEED or seed_value > MAX_EXACT_SEED:
		_panel.present("", "", "Seed 超出可精確表示的整數範圍。")
		return
	var candidate: Dictionary = _view.engine.create_arena(seed_value)
	var fighter := TEXT.fighter(candidate, options.supportedId)
	var ability := "%s\n基礎攻擊 %s　移動速度 %.2f m/s" % [
		TEXT.details(fighter, candidate, _view.engine), fighter.attack, fighter.speed,
	]
	if not _view.engine.configure_match(candidate, options):
		_panel.present(ability, "", "無法套用戰前設定，請檢查選項。")
		return
	_candidate = candidate
	var lines := PackedStringArray()
	for actor in candidate.get("opponents", []):
		lines.append("%s · 支持 %s" % [actor.name, TEXT.fighter_name(candidate, actor.supportedId)])
	_panel.present(ability, "\n".join(lines))


func _commit() -> void:
	# Re-read the form so the final typed or spinner value is validated at submission.
	_preview()
	if _candidate.is_empty():
		return
	var ready_state := _candidate
	var options := _panel.draft_options()
	_options = {"opponentCount": options.opponentCount, "difficulty": options.difficulty}
	_view.engine.set_speed(ready_state, _view.state.speed)
	if not _retry and (_begun or _view.state.status != "ready"):
		_view.round_number += 1
	_begun = true
	_view.install_round(ready_state)
	_panel.hide()
	_view.begin_round()
