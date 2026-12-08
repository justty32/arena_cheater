extends Control

const UI = preload("res://src/ui/shared/widgets.gd")
const TEXT = preload("res://src/ui/arena/arena_text.gd")
const EngineScript = preload("res://src/sim/arena/engine.gd")
const Field = preload("res://src/ui/arena/field/arena_field.gd")
const Hand = preload("res://src/ui/arena/hand/arena_hand.gd")
const MatchSetup = preload("res://src/ui/arena/pregame/arena_match_setup.gd")
const PregamePanel = preload("res://src/ui/arena/pregame/pregame_panel.gd")
const OpponentPanel = preload("res://src/ui/arena/pregame/opponent_panel.gd")
const BALANCE_PATH = "res://data/arena-balance.json"
var engine
var state: Dictionary
var selected_id: String
var round_number = 1
var panels = preload("res://src/ui/arena/compact_panels.gd").new()
var small = false
var refresh_time = 0.0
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
var status_before_press = ""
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
	engine = EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH))
	var page = UI.add(self,VBoxContainer.new(),"Page")
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace = UI.add(page,BoxContainer.new(),"Workspace")
	stage = UI.add(workspace,VBoxContainer.new(),"Stage")
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio = 2.6
	clock_label = UI.label(stage,"Clock")
	var summary = UI.add(stage,HBoxContainer.new(),"SupportSummary")
	support_name = UI.label(summary,"SupportName")
	change_support = UI.button(summary,"ChangeSupport","更換",open_pregame)
	support_hp = UI.add(stage,ProgressBar.new(),"SupportHealth")
	support_hp.show_percentage = false
	support_hp.custom_minimum_size.y = 6
	var field_wrap = UI.add(stage,PanelContainer.new(),"FieldPanel")
	field = UI.add(field_wrap,Field.new(),"ArenaField")
	field.targeted.connect(inspect_target)
	field.cast_requested.connect(aim_at)
	field.card_dropped.connect(drop_card)
	preload("res://src/ui/arena/arena_controls.gd").build_result(self,field_wrap)
	var commands = UI.add(stage,HFlowContainer.new(),"Controls")
	toggle = UI.button(commands,"Start","開始混戰",_start_pressed)
	toggle.button_down.connect(func(): status_before_press = state.status)
	UI.button(commands,"Reset","重開",reset_round.bind(false))
	UI.button(commands,"LoadSeed","設定 seed",_edit_seed)
	speed_box = UI.add(stage,HFlowContainer.new(),"Speeds")
	for speed in [0.25,0.5,1,2,3]:
		var b = UI.button(speed_box,"Speed"+str(speed).replace(".","_"),"%s×"%speed,set_speed.bind(speed))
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
	support = UI.button(inspector,"Support","支持這位鬥士",support_selected)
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

func _layout() -> void:
	small = size.x < 790
	refresh()

func start_round(seed_value: int, supported: String = "", speed: float = 1.0) -> void:
	var solo: Dictionary = engine.create_arena(seed_value)
	if not supported.is_empty() and not TEXT.fighter(solo, supported).is_empty():
		solo.supportedId = supported
	solo.speed = speed
	install_round(solo)
	match_setup.use_solo()

func install_round(ready_state: Dictionary) -> void:
	state = ready_state
	selected_id = state.supportedId
	field.clear_interaction()
	hand.bind(engine,state)
	feedback.text = "選一位鬥士支持，然後開始混戰。"
	for b in roster.get_children():
		roster.remove_child(b)
		b.queue_free()
	for f in state.fighters:
		UI.button(roster,"Fighter_"+f.id,f.name,select_fighter.bind(f.id))
	refresh()

func pregame_open() -> bool:
	return is_instance_valid(pregame) and pregame.visible

func open_pregame() -> void:
	match_setup.open(state.seed)

func _edit_seed() -> void:
	open_pregame()
	seed_input.grab_focus()
	seed_input.select_all()

func reset_round(retry: bool = false) -> void:
	var seed_value: int = state.seed
	if retry:
		match_setup.open(seed_value, true)
		return
	seed_value = -MatchSetup.MAX_EXACT_SEED if seed_value >= MatchSetup.MAX_EXACT_SEED else seed_value + 1
	match_setup.open(seed_value, false, state.fighters[0].id)

func _start_pressed() -> void:
	if status_before_press != "" and status_before_press != state.status:
		status_before_press = ""
		return
	status_before_press = ""
	toggle_battle()

func toggle_battle() -> void:
	if pregame_open():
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
	if state.status == "ready" and not pregame_open():
		_toggle_active_round()

func _toggle_active_round() -> void:
	engine.toggle_arena(state)
	feedback.text = "戰鬥暫停，仍可出牌。" if state.status == "paused" else "選牌後瞄準，右鍵確認施放。"
	refresh()

func set_speed(speed: float) -> void:
	state.speed = speed
	refresh()

func pause_on_focus_loss() -> void:
	if pregame_open():
		return
	if state.get("pendingDeliberation"):
		state.pendingDeliberation.resumeOnChoice = false
	if state.status == "running":
		engine.toggle_arena(state)
	refresh()

func open_details() -> void:
	panels.show_section("Roster")
	panels.show_section("Inspector")
	refresh()
	if layout_host:
		layout_host.ensure_module("roster")
		layout_host.ensure_module("inspector")
	var button = roster.get_node_or_null("Fighter_"+selected_id)
	if button:
		button.grab_focus()

func support_selected() -> void:
	if state.status == "ready":
		match_setup.open(state.seed, false, selected_id)

func select_fighter(id: String) -> void:
	selected_id = id
	refresh()

func inspect_target(target: Dictionary) -> void:
	select_fighter(str(target.get("fighterId", "")))

func aim_at(target: Dictionary) -> void:
	if controls and controls.blocked():
		return
	if hand.exchange or state.get("pendingDeliberation"):
		return
	hand.play(target)
	refresh()

func drop_card(_id: int, _target: Dictionary) -> void:
	# Dragging is never an implicit confirmation.
	pass

func _input(event: InputEvent) -> void:
	if controls:
		controls.capture(event)

func _unhandled_input(event: InputEvent) -> void:
	if controls:
		controls.handle(event)

func _process(delta: float) -> void:
	if state.is_empty() or pregame_open():
		return
	if state.status == "running":
		engine.advance_arena(state,minf(delta,0.1))
		if state.status == "finished":
			hand.clear_choice()
			feedback.text = "本場已結束。查看戰果，或準備下一場。"
			refresh()
			return
		field.present(engine,state,selected_id,_field_card())
	refresh_time += delta
	if refresh_time >= 0.1:
		refresh_time = 0
		refresh()

func _field_card() -> Dictionary:
	var c = hand.card()
	if hand.exchange or state.status == "finished" or state.get("pendingDeliberation"):
		return {}
	return c

func refresh() -> void:
	if state.is_empty() or not is_instance_valid(hand):
		return
	var alive = state.fighters.filter(func(f): return f.hp > 0).size()
	var phase = state.status
	set_process(phase == "running" and not pregame_open())
	var resolving = phase in ["running","paused"] and engine.is_resolving_arena(state)
	var phases = {"ready":"入場就緒","running":"激戰中","paused":"戰鬥暫停","finished":"本場結束"}
	clock_label.text = "%s　／　第 %02d 場　　存活 %d / %d　　%02d:%02d"%["結算中" if resolving else phases[phase],round_number,alive,state.fighters.size(),int(state.time/60),int(state.time)%60]
	if resolving:
		feedback.text = "正在結算在途攻擊或持續傷害。"+("按繼續完成結算。" if phase == "paused" else "")
	var f = TEXT.fighter(state,state.supportedId)
	support_name.text = "◆ 支持　%s　%s / %s%s"%[f.name,f.hp,f.maxHp,"　已陣亡" if f.hp <= 0 else ""]
	if state.supportKillRewardStones:
		support_name.text += "　擊殺獎勵累計 %d 石"%state.supportKillRewardStones
	support_hp.max_value = f.maxHp
	support_hp.value = f.hp
	change_support.visible = phase == "ready"
	toggle.text = {"ready":"戰前準備","running":"Ⅱ 暫停","paused":"▶ 繼續","finished":"準備下一場"}[phase]
	toggle.disabled = state.get("pendingDeliberation") != null
	for b in speed_box.get_children():
		b.set_pressed_no_signal(b.get_meta("speed") == state.speed)
	for i in roster.get_child_count():
		var r = state.fighters[i]
		roster.get_child(i).text = ("◆ " if r.id == state.supportedId else "")+r.name+" · "+("出局" if r.hp<=0 else "%s HP"%r.hp)
	var inspected = TEXT.fighter(state,selected_id)
	if inspected.is_empty():
		inspected = {"name":"尚未選取", "hp":0, "maxHp":1, "stamina":0, "maxStamina":1}
	detail.text = "點選場中鬥士查看詳情。" if selected_id.is_empty() else TEXT.details(inspected,state,engine)
	fighter_hp.max_value = inspected.maxHp
	fighter_hp.value = inspected.hp
	fighter_stamina.max_value = inspected.maxStamina
	fighter_stamina.value = inspected.stamina
	support.visible = phase == "ready"
	support.disabled = selected_id.is_empty() or selected_id == state.supportedId
	recent.text = TEXT.delivery(state,engine)
	recent.visible = not recent.text.is_empty()
	logs.text = "戰報\n"+"\n".join(state.logs.slice(0,5))
	opponent_panel.present(state)
	panels.set_summary("Log",str(state.logs[0]) if state.logs.size()>1 else "")
	result_box.visible = phase == "finished"
	if result_box.visible:
		TEXT.result(state,alive,result_title,result_reason)
		result_reason.text += "\n" + OpponentPanel.result_summary(state)
	field.configure_cast(hand.selected,hand.stones)
	if controls:
		hand.input_blocked = controls.blocked()
		field.interaction_blocked = controls.blocked() or hand.exchange or state.get("pendingDeliberation") != null
	field.present(engine,state,selected_id,_field_card())
	hand.refresh()
