extends ScrollContainer

const UI = preload("res://src/Godot/widgets.gd")
const TEXT = preload("res://src/Godot/arena_text.gd")
const EngineScript = preload("res://src/Core/arena_engine.gd")
const Field = preload("res://src/Godot/Field/arena_field.gd")
const Hand = preload("res://src/Godot/arena_hand.gd")
const BALANCE_PATH = "res://src/arena/data/arena-balance.json"
var engine
var state: Dictionary
var selected_id: String
var round_number = 1
var next_seed = 73022
var panels = preload("res://src/Godot/compact_panels.gd").new()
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

func _ready() -> void:
	engine = EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH))
	follow_focus = true
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var page = UI.add(self,VBoxContainer.new(),"Page")
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace = UI.add(page,BoxContainer.new(),"Workspace")
	stage = UI.add(workspace,VBoxContainer.new(),"Stage")
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio = 2.6
	clock_label = UI.label(stage,"Clock")
	var summary = UI.add(stage,HBoxContainer.new(),"SupportSummary")
	support_name = UI.label(summary,"SupportName")
	change_support = UI.button(summary,"ChangeSupport","更換",open_details)
	support_hp = UI.add(stage,ProgressBar.new(),"SupportHealth")
	support_hp.show_percentage = false
	support_hp.custom_minimum_size.y = 6
	var field_wrap = UI.add(stage,PanelContainer.new(),"FieldPanel")
	field = UI.add(field_wrap,Field.new(),"ArenaField")
	field.targeted.connect(aim_at)
	field.card_dropped.connect(drop_card)
	result_box = UI.add(field_wrap,PanelContainer.new(),"Result")
	result_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var result = UI.add(result_box,VBoxContainer.new(),"Summary")
	result_title = UI.label(result,"Winner")
	result_reason = UI.label(result,"Reason")
	UI.button(result,"Retry","重試本場",reset_round.bind(true))
	UI.button(result,"Next","準備下一場",reset_round.bind(false))
	var commands = UI.add(stage,HFlowContainer.new(),"Controls")
	toggle = UI.button(commands,"Start","開始混戰",_start_pressed)
	toggle.button_down.connect(func(): status_before_press = state.status)
	UI.button(commands,"Reset","重開",reset_round.bind(false))
	seed_input = UI.add(commands,LineEdit.new(),"Seed")
	seed_input.placeholder_text = "Seed"
	seed_input.custom_minimum_size.x = 92
	seed_input.text_submitted.connect(load_seed)
	UI.button(commands,"LoadSeed","套用 seed",func(): load_seed(seed_input.text))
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
	resized.connect(_layout)
	start_round(73021)
	_layout()

func _layout() -> void:
	if not field:
		return
	var narrow = size.x < 790
	small = narrow
	panels.set_compact(small)
	if hand:
		hand.panels.set_compact(small)
	workspace.vertical = small
	field.custom_minimum_size.y = clampf(size.x*0.61,210,360) if small else clampf(size.y*0.48,300,490)
	refresh()

func start_round(seed_value: int, supported: String = "", speed: float = 1.0) -> void:
	state = engine.create_arena(seed_value)
	if supported != "":
		state.supportedId = supported
	state.speed = speed
	selected_id = state.supportedId
	seed_input.text = str(seed_value)
	hand.bind(engine,state)
	feedback.text = "選一位鬥士支持，然後開始混戰。"
	for b in roster.get_children():
		roster.remove_child(b)
		b.queue_free()
	for f in state.fighters:
		UI.button(roster,"Fighter_"+f.id,f.name,select_fighter.bind(f.id))
	refresh()

func load_seed(value: String) -> void:
	if not value.is_valid_int():
		feedback.text = "請輸入整數 seed。"
		return
	round_number += 1
	next_seed = value.to_int()+1
	start_round(value.to_int(),"",state.speed)

func reset_round(retry: bool = false) -> void:
	if retry:
		start_round(state.seed,state.supportedId,state.speed)
		toggle.grab_focus()
	else:
		round_number += 1
		start_round(next_seed,"",state.speed)
		next_seed += 1

func _start_pressed() -> void:
	if status_before_press != "" and status_before_press != state.status:
		status_before_press = ""
		return
	status_before_press = ""
	toggle_battle()

func toggle_battle() -> void:
	if state.get("pendingDeliberation"):
		return
	if state.status == "finished":
		reset_round(false)
	engine.toggle_arena(state)
	feedback.text = "戰鬥暫停，仍可出牌。" if state.status == "paused" else "點牌再點目標，或拖牌進場。"
	refresh()

func set_speed(speed: float) -> void:
	state.speed = speed
	refresh()

func pause_on_focus_loss() -> void:
	if state.get("pendingDeliberation"):
		state.pendingDeliberation.resumeOnChoice = false
	if state.status == "running":
		engine.toggle_arena(state)
	refresh()

func open_details() -> void:
	panels.show_section("Roster")
	panels.show_section("Inspector")
	refresh()
	ensure_control_visible(roster)
	roster.get_node("Fighter_"+selected_id).grab_focus()

func support_selected() -> void:
	if state.status == "ready":
		state.supportedId = selected_id
		feedback.text = "你選擇支持"+TEXT.fighter_name(state,selected_id)+"。"
		ensure_control_visible(field)
		toggle.grab_focus()
		refresh()

func select_fighter(id: String) -> void:
	selected_id = id
	if not hand.exchange and hand.card().get("target") == "fighter" and state.status in ["running","paused"]:
		hand.play({"fighterId":id})
	refresh()

func aim_at(target: Dictionary) -> void:
	var c = hand.card()
	var id = target.get("fighterId","")
	if c.is_empty() or hand.exchange or c.target == "self":
		if id != "":
			selected_id = id
	elif c.target == "fighter":
		if hand.play({"fighterId":id} if id != "" else {}) and id != "":
			selected_id = id
	else:
		hand.play({"x":target.x,"y":target.y})
	refresh()

func drop_card(id: int,target: Dictionary) -> void:
	if hand.selected == id and not hand.exchange and not hand.card().is_empty():
		aim_at(target)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
		hand.cancel()
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			hand.cancel()
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_3 and not seed_input.has_focus():
			var index = event.keycode - KEY_1
			if index < state.hand.size():
				hand.select_card(state.hand[index].id)
				get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if state.is_empty():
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
	if hand.exchange or state.status == "finished" or c.get("target") == "self" or state.get("pendingDeliberation"):
		return {}
	return c

func refresh() -> void:
	if state.is_empty() or not is_instance_valid(hand):
		return
	var alive = state.fighters.filter(func(f): return f.hp > 0).size()
	var phase = state.status
	set_process(phase == "running")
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
	toggle.text = {"ready":"開始混戰","running":"Ⅱ 暫停","paused":"▶ 繼續","finished":"直接開新局"}[phase]
	toggle.disabled = state.get("pendingDeliberation") != null
	for b in speed_box.get_children():
		b.set_pressed_no_signal(b.get_meta("speed") == state.speed)
	for i in roster.get_child_count():
		var r = state.fighters[i]
		roster.get_child(i).text = ("◆ " if r.id == state.supportedId else "")+r.name+" · "+("出局" if r.hp<=0 else "%s HP"%r.hp)
	var inspected = TEXT.fighter(state,selected_id)
	detail.text = TEXT.details(inspected,state,engine)
	fighter_hp.max_value = inspected.maxHp
	fighter_hp.value = inspected.hp
	fighter_stamina.max_value = inspected.maxStamina
	fighter_stamina.value = inspected.stamina
	support.visible = phase == "ready"
	support.disabled = selected_id == state.supportedId
	recent.text = TEXT.delivery(state,engine)
	recent.visible = not recent.text.is_empty()
	logs.text = "戰報\n"+"\n".join(state.logs.slice(0,5))
	panels.set_summary("Log",str(state.logs[0]) if state.logs.size()>1 else "")
	result_box.visible = phase == "finished"
	if result_box.visible:
		TEXT.result(state,alive,result_title,result_reason)
	field.present(engine,state,selected_id,_field_card())
	hand.refresh()
