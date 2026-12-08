extends RefCounted

const TEXT = preload("res://src/ui/arena/arena_text.gd")
const UI = preload("res://src/ui/shared/widgets.gd")
const OpponentPanel = preload("res://src/ui/arena/pregame/opponent_panel.gd")

static func rebuild_roster(view) -> void:
	for b in view.roster.get_children():
		view.roster.remove_child(b)
		b.queue_free()
	for f in view.state.fighters:
		UI.button(view.roster,"Fighter_"+f.id,f.name,view.select_fighter.bind(f.id))

static func refresh(view) -> void:
	if view.state.is_empty() or not is_instance_valid(view.hand):
		return
	var alive = view.state.fighters.filter(func(f): return f.hp > 0).size()
	var phase = view.state.status
	view.set_process(phase == "running" and not view.pregame_open())
	var resolving = phase in ["running","paused"] and view.engine.is_resolving_arena(view.state)
	var phases = {"ready":"入場就緒","running":"激戰中","paused":"戰鬥暫停","finished":"本場結束"}
	view.clock_label.text = "%s　／　第 %02d 場　　存活 %d / %d　　%02d:%02d"%["結算中" if resolving else phases[phase],view.round_number,alive,view.state.fighters.size(),int(view.state.time/60),int(view.state.time)%60]
	if resolving:
		view.feedback.text = "正在結算在途攻擊或持續傷害。"+("按繼續完成結算。" if phase == "paused" else "")
	var f = TEXT.fighter(view.state,view.state.supportedId)
	view.support_name.text = "◆ 支持　%s　%s / %s%s"%[f.name,f.hp,f.maxHp,"　已陣亡" if f.hp <= 0 else ""]
	if view.state.supportKillRewardStones:
		view.support_name.text += "　擊殺獎勵累計 %d 石"%view.state.supportKillRewardStones
	view.support_hp.max_value = f.maxHp
	view.support_hp.value = f.hp
	view.change_support.visible = phase == "ready"
	view.toggle.text = {"ready":"戰前準備","running":"Ⅱ 暫停","paused":"▶ 繼續","finished":"準備下一場"}[phase]
	view.toggle.disabled = view.state.get("pendingDeliberation") != null
	for b in view.speed_box.get_children():
		b.set_pressed_no_signal(b.get_meta("speed") == view.state.speed)
	for i in view.roster.get_child_count():
		var r = view.state.fighters[i]
		view.roster.get_child(i).text = ("◆ " if r.id == view.state.supportedId else "")+r.name+" · "+("出局" if r.hp<=0 else "%s HP"%r.hp)
	var inspected = TEXT.fighter(view.state,view.selected_id)
	if inspected.is_empty():
		inspected = {"name":"尚未選取", "hp":0, "maxHp":1, "stamina":0, "maxStamina":1}
	view.detail.text = "點選場中鬥士查看詳情。" if view.selected_id.is_empty() else TEXT.details(inspected,view.state,view.engine)
	view.fighter_hp.max_value = inspected.maxHp
	view.fighter_hp.value = inspected.hp
	view.fighter_stamina.max_value = inspected.maxStamina
	view.fighter_stamina.value = inspected.stamina
	view.support.visible = phase == "ready"
	view.support.disabled = view.selected_id.is_empty() or view.selected_id == view.state.supportedId
	view.recent.text = TEXT.delivery(view.state,view.engine)
	view.recent.visible = not view.recent.text.is_empty()
	view.logs.text = "戰報\n"+"\n".join(view.state.logs.slice(0,5))
	view.opponent_panel.present(view.state)
	view.panels.set_summary("Log",str(view.state.logs[0]) if view.state.logs.size()>1 else "")
	view.result_box.visible = phase == "finished"
	if view.result_box.visible:
		TEXT.result(view.state,alive,view.result_title,view.result_reason)
		view.result_reason.text += "\n" + OpponentPanel.result_summary(view.state)
	view.field.configure_cast(view.hand.selected,view.hand.stones)
	if view.controls:
		view.hand.input_blocked = view.controls.blocked()
		view.field.interaction_blocked = view.controls.blocked() or view.hand.exchange or view.state.get("pendingDeliberation") != null
	view.field.present(view.engine,view.state,view.selected_id,view.session.field_card())
	view.hand.refresh()
