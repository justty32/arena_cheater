extends Window

signal draft_changed
signal start_requested

const UI = preload("res://src/ui/shared/widgets.gd")
const DIFFICULTIES := ["easy", "normal", "hard"]
const PREFERRED_SIZE := Vector2i(520, 600)
const MINIMUM_SIZE := Vector2i(280, 220)

var seed_input: LineEdit
var opponent_count: SpinBox
var difficulty: OptionButton
var supporter: OptionButton
var start_button: Button
var cancel_button: Button
var opponent_preview: Label
var preview_title: Label
var no_opponents: Label
var _ability: Label
var _error: Label
var _previous_focus: WeakRef


func _init() -> void:
	name = "Pregame"
	title = "戰前準備"
	visible = false
	transient = true
	exclusive = true
	wrap_controls = false


func _ready() -> void:
	theme = UI.theme()
	var frame := PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body := VBoxContainer.new()
	frame.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	var form := VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(form)

	UI.label(form, "SupporterLabel", "支持鬥士")
	supporter = UI.add(form, OptionButton.new(), "Supporter")
	_ability = UI.label(form, "Ability")

	UI.label(form, "SeedLabel", "Seed")
	seed_input = UI.add(form, LineEdit.new(), "Seed")

	UI.label(form, "OpponentCountLabel", "對手巫師人數")
	opponent_count = UI.add(form, SpinBox.new(), "OpponentCount")
	opponent_count.max_value = 6.0
	opponent_count.step = 1.0

	UI.label(form, "DifficultyLabel", "難度")
	difficulty = UI.add(form, OptionButton.new(), "Difficulty")
	for caption in ["簡單", "普通", "困難"]:
		difficulty.add_item(caption)
	UI.label(form, "DifficultyHint", "難度調整對手出手頻率，所有對手使用相同資源規則。")
	preview_title = UI.label(form, "PreviewTitle", "對手預覽")
	opponent_preview = UI.label(form, "OpponentPreview")
	no_opponents = UI.label(form, "NoOpponents", "本場無對手巫師")

	_error = UI.label(body, "Error")
	_error.hide()
	var actions := HBoxContainer.new()
	body.add_child(actions)
	start_button = UI.button(actions, "Start", "開始混戰", func(): start_requested.emit())
	cancel_button = UI.button(actions, "Cancel", "取消", hide)
	seed_input.text_changed.connect(func(_text: String): draft_changed.emit())
	opponent_count.value_changed.connect(_opponent_count_changed)
	difficulty.item_selected.connect(func(_index: int): draft_changed.emit())
	supporter.item_selected.connect(func(_index: int): draft_changed.emit())
	close_requested.connect(hide)
	visibility_changed.connect(_restore_focus)
	get_parent().get_viewport().size_changed.connect(_fit_open_window, CONNECT_DEFERRED)


func open(seed_value: int, fighters: Array, options: Dictionary) -> void:
	var focus := get_parent().get_viewport().gui_get_focus_owner()
	_previous_focus = weakref(focus) if focus != null else null
	seed_input.text = str(seed_value)
	opponent_count.set_value_no_signal(options.opponentCount)
	difficulty.disabled = opponent_count.value == 0.0
	difficulty.select(DIFFICULTIES.find(options.difficulty))
	supporter.clear()
	for fighter in fighters:
		supporter.add_item(fighter.name)
		var index := supporter.item_count - 1
		supporter.set_item_metadata(index, fighter.id)
		if fighter.id == options.supportedId:
			supporter.select(index)
	draft_changed.emit()
	var popup_size := _size_for_host(get_parent().get_viewport().get_visible_rect().size)
	min_size = MINIMUM_SIZE.min(popup_size)
	size = popup_size
	popup_centered(popup_size)
	# Apply the requested size to the embedded window after it has registered with its host.
	_fit_open_window.call_deferred()
	supporter.grab_focus()


func _size_for_host(host_size: Vector2) -> Vector2i:
	return PREFERRED_SIZE.min(Vector2i(host_size * 0.9).max(Vector2i.ONE))


func _fit_open_window() -> void:
	if not visible or not is_inside_tree():
		return
	var host_rect := get_parent().get_viewport().get_visible_rect()
	var popup_size := _size_for_host(host_rect.size)
	min_size = MINIMUM_SIZE.min(popup_size)
	size = popup_size
	position = Vector2i(host_rect.get_center() - Vector2(size) * 0.5)


func draft_options() -> Dictionary:
	return {
		"supportedId": supporter.get_item_metadata(supporter.selected),
		"opponentCount": int(opponent_count.value),
		"difficulty": DIFFICULTIES[difficulty.selected],
	}


func _opponent_count_changed(count: float) -> void:
	difficulty.disabled = count == 0.0
	draft_changed.emit()


func present(ability: String, opponents: String, error: String = "") -> void:
	_ability.text = ability
	opponent_preview.text = opponents
	var has_opponents := opponent_count.value > 0.0
	preview_title.visible = has_opponents
	opponent_preview.visible = has_opponents
	no_opponents.visible = not has_opponents
	_error.text = error
	_error.visible = not error.is_empty()
	start_button.disabled = _error.visible


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			set_input_as_handled()
			hide()


func _unhandled_input(_event: InputEvent) -> void:
	if visible:
		set_input_as_handled()


func _restore_focus() -> void:
	if not visible and _previous_focus != null:
		var focus := _previous_focus.get_ref() as Control
		_previous_focus = null
		if is_instance_valid(focus) and focus.is_visible_in_tree():
			focus.grab_focus()
