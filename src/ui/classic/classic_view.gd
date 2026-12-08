extends VBoxContainer

signal mode_requested(mode: String, seed: int, speed: float)

const EngineScript = preload("res://src/sim/classic/engine.gd")
const Board = preload("classic_board.gd")
const Display = preload("classic_display.gd")
const STATUS = {
	"ready": ["等待開戰", "開始戰鬥"],
	"running": ["戰鬥進行中", "暫停戰鬥"],
	"paused": ["戰鬥已暫停", "繼續戰鬥"],
	"finished": ["戰鬥結束", "再戰一場"],
}
const MODES = {"duel": "雙方對戰", "melee": "四方混戰"}

var _engine: EngineScript = EngineScript.new()
var _state: Dictionary
var _mode: String = "duel"
var _seed: int = 73021
var _initial_speed: float = 1.0
var _selected: String = ""
var _last_log: int = -1
var _board: Board
var _body: BoxContainer
var _status: Label
var _result: Label
var _teams: Label
var _unit: Label
var _log: Label
var _hint: Label
var _feedback: Label
var _influence_label: Label
var _influence: ProgressBar
var _start: Button
var _cheat: Button
var _speed_buttons: Dictionary = {}
var _resource_values: Array[Label] = []
var _resources: Array[ProgressBar] = []
var motion_preference: Callable = Display.prefers_reduced_motion

# The host configures each replacement view before adding it to the tree.
func configure(mode: String, seed: int = 73021, speed: float = 1.0) -> void:
	_mode = mode
	_seed = seed
	_initial_speed = speed


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()
	resized.connect(_layout_body)
	_layout_body()
	_new_battle(_initial_speed)
	_start.grab_focus()


func _build_ui() -> void:
	_label(self, "經典競技場", 24)
	_status = _label(self, "")
	_status.name = "BattleStatus"
	_result = _label(self, "")
	_result.name = "BattleResult"
	var controls: HFlowContainer = HFlowContainer.new()
	add_child(controls)
	for mode: String in MODES:
		var button: Button = _button(controls, MODES[mode], _request_mode.bind(mode))
		button.name = "DuelMode" if mode == "duel" else "MeleeMode"
		button.toggle_mode = true
		button.set_pressed_no_signal(mode == _mode)
		button.disabled = mode == _mode
	_start = _button(controls, "", _toggle)
	_start.name = "StartBattle"
	var reset_button: Button = _button(controls, "重置", _reset)
	reset_button.name = "ResetBattle"
	for speed: float in EngineScript.BATTLE_SPEEDS:
		var button: Button = _button(controls, "%s×" % speed, _set_speed.bind(speed))
		button.name = "Speed%d" % roundi(speed * 100)
		button.toggle_mode = true
		_speed_buttons[speed] = button
	var motion: CheckButton = CheckButton.new()
	motion.name = "ReducedMotion"
	motion.text = "減少動態"
	controls.add_child(motion)
	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 16)
	add_child(_body)
	var field: VBoxContainer = VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(field)
	_board = Board.new()
	_board.name = "BattleBoard"
	_board.custom_minimum_size = Vector2(280, 300)
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.unit_selected.connect(_select_unit)
	field.add_child(_board)
	motion.toggled.connect(_board.set_reduced_motion)
	motion.button_pressed = motion_preference.call()
	var guide: Label = _label(field, "金色箭矢 · 橘色火球 · 藍紫魔力彈 · 虛線為攻擊目標", 13)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 252.0
	_body.add_child(panel)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#202a23")
	style.border_color = Color("#495348")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 12.0)
	panel.add_theme_stylebox_override("panel", style)
	var sidebar: VBoxContainer = VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 6)
	panel.add_child(sidebar)
	_label(sidebar, "參戰陣營", 17)
	_teams = _label(sidebar, "")
	_teams.name = "TeamCounts"
	sidebar.add_child(HSeparator.new())
	_label(sidebar, "鬥士狀態", 17)
	_unit = _label(sidebar, "")
	_unit.name = "SelectedUnit"
	for title: String in Display.RESOURCE_NAMES:
		var value: Label = _label(sidebar, title, 13)
		value.name = "%sValue" % Display.RESOURCE_KEYS[_resources.size()]
		_resource_values.append(value)
		var bar: ProgressBar = _bar(sidebar, Display.RESOURCE_COLORS[_resources.size()])
		bar.name = "%sBar" % Display.RESOURCE_KEYS[_resources.size()]
		_resources.append(bar)
	sidebar.add_child(HSeparator.new())
	_influence_label = _label(sidebar, "場邊影響力", 17)
	_influence_label.name = "InfluenceValue"
	_influence = _bar(sidebar, Color("#c5ac7a"))
	_influence.name = "InfluenceBar"
	_influence.custom_minimum_size.y = 18
	_cheat = _button(sidebar, "偷渡藥劑 · %s 影響力" % EngineScript.CHEAT_COST, _use_cheat)
	_cheat.name = "CheatButton"
	_cheat.tooltip_text = "生命 +%d · 耐力 +%d" % [EngineScript.CHEAT_HEAL, EngineScript.CHEAT_STAMINA]
	_hint = _label(sidebar, "", 13)
	_hint.name = "CheatHint"
	_feedback = _label(sidebar, "", 13)
	_feedback.name = "CheatFeedback"
	sidebar.add_child(HSeparator.new())
	_label(sidebar, "戰場紀事", 17)
	_log = _label(sidebar, "", 13)
	_log.name = "BattleLog"


func _layout_body() -> void:
	_body.vertical = size.x < 680


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var previous: float = _state.elapsed
	_engine.advance_battle(_state, minf(delta, 0.1))
	if _state.elapsed != previous or _state.status != "running":
		_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		if is_node_ready() and not _state.is_empty() and _state.status == "running":
			if what == NOTIFICATION_APPLICATION_FOCUS_OUT or not is_visible_in_tree():
				_toggle()


func _request_mode(mode: String) -> void:
	if mode != _mode:
		mode_requested.emit(mode, _seed + 1, float(_state.speed))


func _new_battle(speed: float) -> void:
	_state = _engine.create_battle(_mode, _seed)
	_engine.set_speed(_state, speed)
	_selected = ""
	for unit: Dictionary in _state.units:
		if unit.team == 0:
			_selected = unit.id
			break
	_last_log = -1
	_feedback.hide()
	_board.reset_effects()
	_refresh()


func _toggle() -> void:
	if _state.status == "finished":
		_reset()
	_engine.toggle_battle(_state)
	_refresh()


func _reset() -> void:
	_seed += 1
	_new_battle(float(_state.speed))


func _set_speed(speed: float) -> void:
	_engine.set_speed(_state, speed)
	_refresh()


func _select_unit(id: String) -> void:
	_selected = id
	_refresh()


func _use_cheat() -> void:
	if _engine.use_cheat(_state, _selected):
		_feedback.text = _state.events.back().text
		_feedback.show()
	_refresh()


func _refresh() -> void:
	set_process(_state.status == "running")
	_board.present(_state, _selected)
	var clock: String = Display.format_time(_state.elapsed)
	_status.text = "%s  ·  %s" % [STATUS[_state.status][0], clock]
	_result.visible = _state.status == "finished"
	if _result.visible:
		_result.text = "%s · 交戰 %s · 暗中介入 %d 次" % [Display.result_title(_state), clock, _state.cheatCount]
	_start.text = STATUS[_state.status][1]
	for speed: float in _speed_buttons:
		_speed_buttons[speed].set_pressed_no_signal(is_equal_approx(speed, float(_state.speed)))
	_teams.text = Display.team_summary(_state)
	var unit: Dictionary = Display.find_unit(_state, _selected)
	if not unit.is_empty():
		_refresh_unit(unit)
	_influence.max_value = _state.maxInfluence
	_influence.value = _state.influence
	_influence_label.text = "場邊影響力  %d / %d" % [_state.influence, _state.maxInfluence]
	var reason: String = Display.cheat_blocker(_state, unit)
	_cheat.disabled = not reason.is_empty()
	_hint.text = reason if _cheat.disabled else "時機到了。遞送藥劑，幫他再撐一會。"
	_refresh_log()


func _refresh_unit(unit: Dictionary) -> void:
	var target: Dictionary = Display.target_of(_state, unit)
	var coordinate: String = "%s%d" % [String.chr(65 + int(unit.x)), EngineScript.BOARD_SIZE - int(unit.y)]
	_unit.text = "%s  ·  %s\n%s%s\n攻擊 %s   護甲 %s   射程 %s 格" % [
		Display.unit_title(unit), coordinate, Display.action_label(_state, unit),
		"  →  %s" % Display.unit_title(target) if not target.is_empty() else "",
		unit.attack, unit.armor, unit.range,
	]
	_unit.add_theme_color_override("font_color", Display.TEAM_COLORS[unit.team])
	for index in _resources.size():
		var amount: float = unit[Display.RESOURCE_KEYS[index]]
		var limit: float = unit[Display.RESOURCE_MAX_KEYS[index]]
		_resource_values[index].text = "%s  %d / %s" % [Display.RESOURCE_NAMES[index], ceili(amount), limit]
		_resources[index].max_value = maxf(1.0, limit)
		_resources[index].value = amount


func _refresh_log() -> void:
	var events: Array = _state.events
	var newest: int = events.back().id if not events.is_empty() else 0
	if newest == _last_log:
		return
	_last_log = newest
	var lines: PackedStringArray = []
	for index in range(events.size() - 1, maxi(-1, events.size() - 6), -1):
		var event: Dictionary = events[index]
		lines.append("%s  %s" % [Display.format_time(event.time), event.text])
	_log.text = "\n".join(lines)


func _label(parent: Control, value: String, font_size: int = 15) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _button(parent: Control, value: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = value
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _bar(parent: Control, color: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 5
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar
