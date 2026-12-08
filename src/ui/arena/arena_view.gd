extends Control

const UI = preload("res://src/ui/shared/widgets.gd")
const Session = preload("res://src/ui/arena/arena_session.gd")
const Hud = preload("res://src/ui/arena/arena_hud.gd")
const Field = preload("res://src/ui/arena/field/arena_field.gd")
const Hand = preload("res://src/ui/arena/hand/arena_hand.gd")
const MatchSetup = preload("res://src/ui/arena/pregame/arena_match_setup.gd")
const PregamePanel = preload("res://src/ui/arena/pregame/pregame_panel.gd")
const OpponentPanel = preload("res://src/ui/arena/pregame/opponent_panel.gd")
var session = Session.new()
var engine:
	get: return session.engine
	set(value): session.engine = value
var state: Dictionary:
	get: return session.state
	set(value): session.state = value
var selected_id: String:
	get: return session.selected_id
	set(value): session.selected_id = value
var round_number:
	get: return session.round_number
	set(value): session.round_number = value
var panels = preload("res://src/ui/arena/compact_panels.gd").new()
var page: VBoxContainer
var workspace: BoxContainer
var stage: VBoxContainer
var sidebar: VBoxContainer
var field
var hand
var clock_label: Label
var support: Button
var support_name: Label
var support_hp: ProgressBar
var toggle: Button
var seed_input: LineEdit
var speed_box: HFlowContainer
var roster: HFlowContainer
var detail: Label
var fighter_hp: ProgressBar
var fighter_stamina: ProgressBar
var logs: Label
var recent: Label
var feedback: Label
var result_box: PanelContainer
var result_title: Label
var result_reason: Label
var change_support: Button
var controls
var layout_host
var pregame: PregamePanel
var match_setup: MatchSetup
var opponent_panel: OpponentPanel

func _exit_tree() -> void:
	if controls:
		controls.release()

func _ready() -> void:
	get_viewport().gui_embed_subwindows = true
	session.setup(self)
	page = UI.add(self,VBoxContainer.new(),"Page")
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace = UI.add(page,BoxContainer.new(),"Workspace")
	stage = UI.add(workspace,VBoxContainer.new(),"Stage")
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio = 2.6
	clock_label = UI.label(stage,"Clock")
	var summary = UI.add(stage,HBoxContainer.new(),"SupportSummary")
	support_name = UI.label(summary,"SupportName")
	change_support = UI.button(summary,"ChangeSupport","更換",session.open_pregame)
	support_hp = UI.add(stage,ProgressBar.new(),"SupportHealth")
	support_hp.show_percentage = false
	support_hp.custom_minimum_size.y = 6
	var field_wrap = UI.add(stage,PanelContainer.new(),"FieldPanel")
	field = UI.add(field_wrap,Field.new(),"ArenaField")
	field.targeted.connect(session.inspect_target)
	field.cast_requested.connect(session.aim_at)
	preload("res://src/ui/arena/arena_controls.gd").build_result(self,field_wrap)
	var commands = UI.add(stage,HFlowContainer.new(),"Controls")
	toggle = UI.button(commands,"Start","開始混戰",session._start_pressed)
	toggle.button_down.connect(func(): session.status_before_press = state.status)
	UI.button(commands,"Reset","重開",session.reset_round.bind(false))
	UI.button(commands,"LoadSeed","設定 seed",_edit_seed)
	speed_box = UI.add(stage,HFlowContainer.new(),"Speeds")
	for speed in [0.25,0.5,1,2,3]:
		var b = UI.button(speed_box,"Speed"+str(speed).replace(".","_"),"%s×"%speed,session.set_speed.bind(speed))
		b.toggle_mode = true
		b.set_meta("speed",speed)
	recent = UI.label(stage,"Delivery")
	var hand_panel = UI.add(stage,PanelContainer.new(),"HandPanel")
	var hand_layout = UI.add(hand_panel,VBoxContainer.new(),"Layout")
	feedback = UI.label(hand_layout,"Feedback")
	hand = UI.add(hand_layout,Hand.new(),"Hand")
	hand.feedback.connect(func(message): feedback.text = message)
	hand.changed.connect(refresh)
	hand.cast_committed.connect(field.notice_cast)
	hand.confirm_requested.connect(func(): field.confirm_saved_target())
	sidebar = UI.add(workspace,VBoxContainer.new(),"Sidebar")
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster = UI.add(sidebar,HFlowContainer.new(),"Roster")
	panels.register(sidebar,"Roster","鬥士名單",[roster])
	var inspector = UI.add(sidebar,VBoxContainer.new(),"Inspector")
	detail = UI.label(inspector,"FighterDetail")
	fighter_hp = UI.meter(inspector,"FighterHealth",Color("#8bc795"))
	fighter_stamina = UI.meter(inspector,"FighterStamina",Color("#e4c77d"))
	support = UI.button(inspector,"Support","支持這位鬥士",session.support_selected)
	panels.register(sidebar,"Inspector","鬥士詳情",[inspector])
	logs = UI.label(sidebar,"BattleLog")
	panels.register(sidebar,"Log","戰報",[logs])
	opponent_panel = OpponentPanel.new()
	UI.add(sidebar,opponent_panel,"OpponentDetails")
	opponent_panel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resized.connect(_layout)
	install_round(engine.create_arena(73021))
	controls = preload("res://src/ui/arena/arena_controls.gd").new()
	controls.setup(self,commands)
	layout_host = preload("res://src/ui/arena/layout/arena_layout.gd").new()
	add_child(layout_host)
	layout_host.input_config = controls.config
	layout_host.install(self)
	layout_host.editing_changed.connect(controls.on_layout_editing)
	layout_host.message.connect(func(message): feedback.text = message)
	controls.settings.ui_scale_requested.connect(layout_host.set_ui_scale)
	controls.settings.layout_reset_requested.connect(layout_host.reset_layout)
	layout_host.ui_scale_changed.connect(controls.settings.set_layout_scale)
	controls.settings.set_layout_scale(layout_host.get_ui_scale())
	match_setup = MatchSetup.new()
	add_child(match_setup)
	pregame = match_setup.install(self)
	seed_input = pregame.seed_input
	_layout()
	match_setup.open_initial.call_deferred()

func layout_parts() -> Dictionary:
	var parts: Dictionary = hand.layout_parts()
	parts.cards.append_array([feedback, recent])
	parts.merge({"field": field, "hand": hand, "page": page, "commands": toggle.get_parent(),
		"speed_box": speed_box, "clock": clock_label, "roster": [roster],
		"inspector": [detail.get_parent()], "support": [support_name.get_parent(), support_hp],
		"log": [logs], "opponents": [opponent_panel]})
	return parts

func _layout() -> void:
	refresh()

func start_round(seed_value: int, supported: String = "", speed: float = 1.0) -> void: session.start_round(seed_value, supported, speed)

func install_round(ready_state: Dictionary) -> void: session.install_round(ready_state)

func pregame_open() -> bool:
	return is_instance_valid(pregame) and pregame.visible

func _edit_seed() -> void:
	session.open_pregame()
	seed_input.grab_focus()
	seed_input.select_all()

func reset_round(retry: bool = false) -> void: session.reset_round(retry)

func toggle_battle() -> void: session.toggle_battle()

func begin_round() -> void: session.begin_round()

func set_speed(speed: float) -> void: session.set_speed(speed)

func pause_on_focus_loss() -> void: session.pause_on_focus_loss()

func select_fighter(id: String) -> void: session.select_fighter(id)

func _input(event: InputEvent) -> void:
	if controls:
		controls.capture(event)

func _unhandled_input(event: InputEvent) -> void:
	if controls:
		controls.handle(event)

func _process(delta: float) -> void:
	session.tick(delta)

func refresh() -> void: Hud.refresh(self)
