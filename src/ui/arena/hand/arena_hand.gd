extends VBoxContainer

const UI = preload("res://src/ui/shared/widgets.gd")
const HandCards = preload("res://src/ui/arena/hand/hand_cards.gd")
const HandResources = preload("res://src/ui/arena/hand/hand_resources.gd")
const PAGE_SIZE: int = 4
const TEXT = preload("res://src/ui/arena/arena_text.gd")
signal changed
signal cast_committed(card_id: String, target: Dictionary)
signal confirm_requested
signal feedback(message: String)
var engine
var state: Dictionary
var selected = -1
var exchange = false
var input_blocked: bool = false
var stones: Array = []
var cards_row: HBoxContainer
var pager: HBoxContainer
var page: int = 0
var _previous_page: Button
var _next_page: Button
var _page_count: Label
var input_config:
	set(config):
		if input_config != null and input_config.has_signal("changed"):
			input_config.disconnect("changed", _refresh_bindings)
		input_config = config
		if input_config != null and input_config.has_signal("changed"):
			input_config.connect("changed", _refresh_bindings)
		_refresh_bindings()
var stones_row: HFlowContainer
var actions: HFlowContainer
var offers: VBoxContainer
var payment: Label
var upcoming: Label
var signature: Array = []
var cooldown: Button
var can_refresh = false
var panels = preload("res://src/ui/arena/compact_panels.gd").new()
var effect: Label
var stone_summary: Label
var exchange_actions: HFlowContainer

func layout_parts() -> Dictionary:
	# Arena layout mounts these nodes into its panels in this order.
	return {"cards": [cards_row, pager, offers, upcoming], "payment": [stone_summary, payment, stones_row],
		"effect": [effect, actions], "exchange": [exchange_actions]}

func _ready() -> void:
	cards_row = UI.add(self,HBoxContainer.new(),"Cards")
	pager = UI.add(self,HBoxContainer.new(),"Pager")
	_previous_page = UI.button(pager, "PreviousPage", "", change_page.bind(-1))
	_page_count = UI.label(pager, "PageCount")
	_page_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next_page = UI.button(pager, "NextPage", "", change_page.bind(1))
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
	page = 0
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

func _refresh_bindings() -> void:
	refresh(true)

func _binding_label(action: String, fallback: String) -> String:
	return fallback if input_config == null else input_config.binding_label(action)

func _total_pages() -> int:
	return maxi(1, ceili(state.hand.size() / float(PAGE_SIZE)))

func select_slot(index0: int) -> void:
	if state.is_empty() or index0 < 0 or index0 >= PAGE_SIZE:
		return
	var absolute: int = page * PAGE_SIZE + index0
	if absolute < state.hand.size():
		select_card(state.hand[absolute].id)

func change_page(delta: int) -> void:
	if state.is_empty() or state.get("pendingDeliberation") != null:
		return
	var next_page: int = clampi(page + delta, 0, _total_pages() - 1)
	if next_page == page:
		return
	page = next_page
	if not exchange and selected >= 0:
		clear_choice()
		feedback.emit("已取消選牌。")
	update_view()

func select_card(id: int, drag: bool = false) -> void:
	if drag or state.is_empty() or state.status == "finished" or state.get("pendingDeliberation") != null:
		return
	if not state.hand.any(func(instance): return instance.id == id):
		return
	selected = -1 if selected == id else id
	var c = card()
	if c.get("target") == "self":
		panels.show_section("Payment")
	if not exchange:
		var auto_ids = engine.find_payment(state, c.cost) if not c.is_empty() else null
		stones = auto_ids if auto_ids != null else []
	feedback.emit(str(c.get("description", "已取消選牌。")))
	update_view()

func _request_confirm() -> void:
	if not input_blocked and not exchange and state.get("pendingDeliberation") == null and not card().is_empty() and engine.can_use_cards(state):
		confirm_requested.emit()

func _play_self() -> void:
	if not input_blocked and card().get("target") == "self":
		play({})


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
	if input_blocked:
		return false
	var c = card()
	if c.is_empty() or exchange or state.get("pendingDeliberation") != null:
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
	cast_committed.emit(c.id, target)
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
	if not can_refresh or state.is_empty():
		return
	var total: int = _total_pages()
	page = clampi(page, 0, total - 1)
	if selected >= 0 and card().is_empty():
		selected = -1
		if not exchange:
			stones = []
	var remaining = maxf(0,state.redrawAvailableAt-state.time)
	var active: bool = not input_blocked and engine.can_use_cards(state)
	var offer = state.get("pendingDeliberation")
	var slot_labels: Array[String] = []
	for slot in PAGE_SIZE:
		slot_labels.append(_binding_label("slot_%d" % (slot + 1), str(slot + 1)))
	var previous_key: String = _binding_label("page_prev", "Q")
	var next_key: String = _binding_label("page_next", "E")
	var confirm_key: String = _binding_label("confirm", "滑鼠右鍵")
	var key = [state.hand,state.stones,state.status,offer,state.knownUpcomingCount,selected,exchange,
		stones,active,remaining>0,panels.compact,page,slot_labels,previous_key,next_key,confirm_key]
	if not force and signature == key:
		if is_instance_valid(cooldown) and remaining > 0:
			cooldown.text = "換石冷卻 %.1f 秒" % remaining
		return
	signature = key.duplicate(true)
	var c = card()
	var start: int = page * PAGE_SIZE
	HandCards.show_page(self, state.hand.slice(start, start + PAGE_SIZE), slot_labels,
		state.status == "finished" or offer != null)
	_previous_page.text = "上一頁 %s" % previous_key
	_next_page.text = "下一頁 %s" % next_key
	_previous_page.disabled = page == 0
	_next_page.disabled = page == total - 1
	_page_count.text = "%d / %d" % [page + 1, total]
	pager.visible = offer == null
	var stones_locked: bool = state.status == "finished" or offer != null or (not exchange and c.is_empty())
	HandResources.show_stones(stones_row, stone_summary, state.stones, stones, stones_locked, toggle_stone)
	empty(actions)
	empty(exchange_actions)
	cooldown = null
	var status = {} if c.is_empty() else engine.payment_status(state,c.cost,stones)
	payment.text = "每次成功出牌，補兩顆魔法石與一張手牌。"
	effect.text = c.get("description", "選牌後瞄準目標，以%s確認施放。" % confirm_key)
	if exchange:
		payment.text = "棄 %d 石 → 抽 %d 石，另補一牌" % [stones.size(),stones.size()+1]
		UI.button(exchange_actions,"ConfirmExchange","確認換石",confirm_exchange).disabled = not active or c.is_empty() or stones.is_empty()
	else:
		if not c.is_empty():
			payment.text = "%s · 支付 %d / %d 顆 · %s" % [c.name,status.selectedCount,status.requiredCount,TEXT.payment(status)]
			UI.button(actions,"AutoPay","自動選石",auto_pay)
			if c.target == "self":
				var action = "查看牌序" if c.id == "intuition" else "抽三選一"
				UI.button(actions,"SelfPay","支付藍石，"+action,_play_self).disabled = not active or not status.valid
			else:
				UI.button(actions, "ConfirmCast", "確認施放", _request_confirm).disabled = not active
				effect.text += "\n以%s確認，或點選落點後按確認施放。" % confirm_key
		cooldown = UI.button(exchange_actions,"Exchange","棄牌換石" if remaining <= 0 else "換石冷卻 %.1f 秒"%remaining,begin_exchange)
		cooldown.disabled = not active or remaining > 0
	if exchange or not c.is_empty():
		UI.button(actions,"Cancel","取消",cancel)
	empty(offers)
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
