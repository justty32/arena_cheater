extends VBoxContainer

const UI = preload("res://src/Godot/widgets.gd")
const CardButton = preload("res://src/Godot/card_button.gd")
const CardArt = preload("res://src/Godot/card_art.gd")
const TEXT = preload("res://src/Godot/arena_text.gd")
signal changed
signal feedback(message: String)
var engine
var state: Dictionary
var selected = -1
var exchange = false
var stones: Array = []
var cards_row: HBoxContainer
var stones_row: HFlowContainer
var actions: HFlowContainer
var offers: VBoxContainer
var payment: Label
var upcoming: Label
var signature: Array = []
var cooldown: Button
var can_refresh = false
var panels = preload("res://src/Godot/compact_panels.gd").new()
var effect: Label
var stone_summary: Label
var exchange_actions: HFlowContainer

func _ready() -> void:
	cards_row = UI.add(self,HBoxContainer.new(),"Cards")
	stone_summary = UI.label(self,"StoneSummary")
	upcoming = UI.label(self,"Upcoming")
	effect = UI.label(self,"Effect")
	panels.register(self,"Effect","完整效果與操作說明",[effect])
	payment = UI.label(self,"Payment")
	stones_row = UI.add(self,HFlowContainer.new(),"Stones")
	panels.register(self,"Payment","改選支付石",[stones_row])
	actions = UI.add(self,HFlowContainer.new(),"Actions")
	exchange_actions = UI.add(self,HFlowContainer.new(),"ExchangeActions")
	panels.register(self,"Exchange","棄牌換石",[exchange_actions])
	offers = UI.add(self,VBoxContainer.new(),"Deliberation")
	can_refresh = true

func bind(e, s: Dictionary) -> void:
	engine = e
	state = s
	clear_choice()
	refresh(true)

func card() -> Dictionary:
	for h in state.hand:
		if h.id == selected:
			return engine.cards[h.cardId]
	return {}

func clear_choice() -> void:
	selected = -1
	exchange = false
	stones = []

func cancel() -> void:
	clear_choice()
	feedback.emit("已取消，沒有消耗資源。")
	update_view()

func update_view() -> void:
	refresh(true)
	changed.emit()

func select_card(id: int, drag: bool = false) -> void:
	if state.status == "finished" or state.get("pendingDeliberation"):
		return
	if selected == id and drag:
		return
	selected = -1 if selected == id else id
	var c = card()
	if c.get("target") == "self":
		panels.show_section("Payment")
	if not exchange:
		var auto_ids = engine.find_payment(state,c.cost) if not c.is_empty() else null
		stones = auto_ids if auto_ids != null else []
	feedback.emit(str(c.get("description","已取消選牌。")))
	# Retain the source button throughout a native drag.
	signature = []
	if drag:
		changed.emit()
	else:
		update_view()

func auto_pay() -> void:
	var c = card()
	if c.is_empty() or exchange:
		return
	var found = engine.find_payment(state,c.cost)
	stones = found if found != null else []
	update_view()

func toggle_stone(id: int) -> void:
	if id in stones:
		stones.erase(id)
	else:
		stones.append(id)
	update_view()

func begin_exchange() -> void:
	panels.show_section("Payment")
	exchange = true
	stones = []
	feedback.emit("選擇放棄的手牌與至少一顆魔法石。")
	update_view()

func confirm_exchange() -> void:
	var count = stones.size()
	if exchange and engine.redraw_stones(state,selected,stones):
		clear_choice()
		feedback.emit("已棄 %d 石，補 %d 石與一張牌。" % [count,count+1])
	update_view()

func play(target: Dictionary) -> bool:
	var c = card()
	if c.is_empty() or exchange:
		return false
	var validation = engine.validate_card_play(state,selected,target,stones)
	if not validation.ok:
		feedback.emit(TEXT.reason(validation.reason)+" 沒有消耗資源。")
		return false
	var hits: Array = []
	if c.target == "area":
		for f in engine.area_spell_targets(state.fighters,c,target):
			hits.append(f.id)
	if not engine.play_card(state,selected,target,stones):
		return false
	var message = c.name+"已施放。"
	if c.target == "area":
		message += "命中 %d 位鬥士%s。" % [hits.size(),"，包括你的支持者" if state.supportedId in hits else ""]
	elif c.target == "ground":
		message += "暫停在途，續戰後繼續。" if state.status == "paused" else "請查看投送回饋。"
	elif c.target == "trap":
		message += "已布置，0.6 遊戲秒後生效。"
	elif c.target == "fighter":
		message += TEXT.fighter_name(state,target.fighterId)
	clear_choice()
	feedback.emit(message)
	update_view()
	if state.get("pendingDeliberation"):
		var first_choice = offers.get_node_or_null("Choice0")
		if first_choice:
			first_choice.grab_focus()
	return true

func choose(offer: Dictionary,index: int) -> void:
	if engine.choose_deliberation(state,offer,index):
		feedback.emit("已將選中的牌加入手牌。")
		update_view()
		if cards_row.get_child_count() > 0:
			cards_row.get_child(-1).grab_focus()

func empty(row: Control) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()

func refresh(force: bool = false) -> void:
	if not can_refresh or state.is_empty() or get_viewport().gui_is_dragging():
		return
	var remaining = maxf(0,state.redrawAvailableAt-state.time)
	var active = engine.can_use_cards(state)
	var key = [state.hand,state.stones,state.status,state.get("pendingDeliberation"),state.knownUpcomingCount,selected,exchange,stones,active,remaining>0,panels.compact]
	if not force and signature == key:
		if is_instance_valid(cooldown) and remaining > 0:
			cooldown.text = "換石冷卻 %.1f 秒" % remaining
		return
	signature = key.duplicate(true)
	var c = card()
	# Reuse hand buttons so keyboard focus and drag gestures survive payment edits.
	var kept = []
	for h in state.hand:
		var data = engine.cards[h.cardId]
		var id = "Card%d" % h.id
		var b = cards_row.get_node_or_null(id)
		if not b:
			b = CardButton.new()
			UI.add(cards_row,b,id)
			b.hand_id = h.id
			b.pressed.connect(select_card.bind(h.id))
			b.drag_started.connect(_drag)
			b.drag_cancelled.connect(cancel)
			b.drag_finished.connect(refresh.bind(true),CONNECT_DEFERRED)
		kept.append(b)
		b.draggable = not exchange and data.target != "self"
		b.disabled = state.status == "finished" or state.get("pendingDeliberation") != null
		b.toggle_mode = true
		b.set_pressed_no_signal(selected == h.id)
		b.tooltip_text = data.description
		b.icon = CardArt.icon(data.id,data.color)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.modulate = Color(data.color).lightened(0.4)
		var affordable = engine.find_payment(state,data.cost) != null
		b.text = "%d  %s\n%s · %s%s" % [kept.size(),data.name,data.subtitle,TEXT.cost(data.cost),"" if affordable else "（不足）"]
		if panels.compact:
			b.text = "%s\n%s%s"%[data.name,TEXT.cost(data.cost).replace(" ","").replace("任意",""),"" if affordable else " ×"]
		b.accessibility_name = "%s，費用 %s。%s"%[data.name,TEXT.cost(data.cost),data.description]
	for old in cards_row.get_children():
		if old not in kept:
			cards_row.remove_child(old)
			old.queue_free()
	var counts: Dictionary = {}
	var owned: Array[int] = []
	for stone in state.stones:
		counts[stone.color] = counts.get(stone.color,0)+1
		owned.append(stone.id)
		var name_id = "Stone%d"%stone.id
		var b = stones_row.get_node_or_null(name_id)
		if not b:
			b = UI.button(stones_row,name_id,"",toggle_stone.bind(stone.id))
			b.set_meta("stone_id",stone.id)
		b.text = TEXT.COLORS[stone.color]
		b.toggle_mode = true
		b.set_pressed_no_signal(stone.id in stones)
		b.disabled = state.status == "finished" or state.get("pendingDeliberation") != null or (not exchange and c.is_empty())
		b.modulate = Color(TEXT.TINTS[stone.color])
	for old in stones_row.get_children():
		if old.get_meta("stone_id") not in owned:
			stones_row.remove_child(old)
			old.queue_free()
	var summary: Array[String] = []
	for color in TEXT.COLORS:
		if counts.has(color):
			summary.append("%s %d"%[TEXT.COLORS[color],counts[color]])
	stone_summary.text = "魔法石袋　"+"　".join(summary)
	empty(actions)
	empty(exchange_actions)
	cooldown = null
	var status = {} if c.is_empty() else engine.payment_status(state,c.cost,stones)
	payment.text = "每次成功出牌，補兩顆魔法石與一張手牌。"
	effect.text = c.get("description","選牌後點擊鬥士施法，或點擊場地投送。")
	if exchange:
		payment.text = "棄 %d 石 → 抽 %d 石，另補一牌" % [stones.size(),stones.size()+1]
		UI.button(exchange_actions,"ConfirmExchange","確認換石",confirm_exchange).disabled = not active or c.is_empty() or stones.is_empty()
	else:
		if not c.is_empty():
			payment.text = "%s · 支付 %d / %d 顆 · %s" % [c.name,status.selectedCount,status.requiredCount,TEXT.payment(status)]
			UI.button(actions,"AutoPay","自動選石",auto_pay)
			if c.target == "self":
				var action = "查看牌序" if c.id == "intuition" else "抽三選一"
				UI.button(actions,"SelfPay","支付藍石，"+action,play.bind({})).disabled = not active or not status.valid
		cooldown = UI.button(exchange_actions,"Exchange","棄牌換石" if remaining <= 0 else "換石冷卻 %.1f 秒"%remaining,begin_exchange)
		cooldown.disabled = not active or remaining > 0
	if exchange or not c.is_empty():
		UI.button(actions,"Cancel","取消",cancel)
	empty(offers)
	var offer = state.get("pendingDeliberation")
	cards_row.visible = offer == null
	if offer:
		UI.label(offers,"Prompt","謹慎思考 · 選一張加入手牌 · "+("選完自動繼續" if offer.resumeOnChoice else "選完保持暫停"))
		for i in offer.candidates.size():
			var data = engine.cards[offer.candidates[i]]
			var b = UI.button(offers,"Choice%d"%i,"%s · %s\n%s"%[data.name,TEXT.cost(data.cost),data.description],choose.bind(offer,i))
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upcoming.visible = state.knownUpcomingCount > 0 and state.status != "finished" and not engine.is_resolving_arena(state)
	var preview: Array[String] = []
	for id in engine.known_upcoming_cards(state):
		var data = engine.cards[id]
		preview.append(("%s：%s（%s）")%["下一張" if preview.is_empty() else "再下一張",data.name,TEXT.cost(data.cost)])
	upcoming.text = "　".join(preview)

func _drag(id: int) -> void:
	select_card(id,true)
