extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Stones = preload("res://src/sim/arena/rules/stones.gd")

static func shuffle_cards(state: Dictionary, pile: Array) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j = floori(Stones.random(state) * (i + 1))
		var card_id = pile[i]
		pile[i] = pile[j]
		pile[j] = card_id

static func take_top_card(state: Dictionary) -> Variant:
	if state.deck.is_empty() and not state.discard.is_empty():
		state.deck = state.discard.duplicate()
		state.discard.clear()
		shuffle_cards(state, state.deck)
		state.knownUpcomingCount = 0
	if state.deck.is_empty():
		return null
	if state.knownUpcomingCount > 0:
		state.knownUpcomingCount -= 1
	return state.deck.pop_back()

static func add_hand_card(state: Dictionary, card_id: String) -> void:
	state.hand.append({"id": state.nextId, "cardId": card_id})
	state.nextId += 1

static func draw_card(state: Dictionary) -> void:
	var card_id = take_top_card(state)
	if card_id != null:
		add_hand_card(state, card_id)

static func reveal_upcoming_cards(ctx: Config, state: Dictionary) -> void:
	if state.deck.size() < ctx.balance.intuitionCount and not state.discard.is_empty():
		var recycled: Array = state.discard.duplicate()
		state.discard.clear()
		shuffle_cards(state, recycled)
		# Draws pop from the end, so the original top stays ahead of recycled cards.
		recycled.append_array(state.deck)
		state.deck = recycled
	state.knownUpcomingCount = mini(ctx.balance.intuitionCount, state.deck.size())

static func known_upcoming_cards(state: Dictionary) -> Array:
	if state.knownUpcomingCount == 0:
		return []
	var upcoming: Array = state.deck.slice(-state.knownUpcomingCount)
	upcoming.reverse()
	return upcoming

static func initialize_cards(ctx: Config, state: Dictionary) -> void:
	state.deck = []
	for card_id in ctx.cards:
		for copy_index in range(int(ctx.balance.deckCopies)):
			state.deck.append(card_id)
	shuffle_cards(state, state.deck)
	for draw_index in range(int(ctx.balance.initialHand)):
		draw_card(state)
	Stones.draw_stones(state, ctx.balance.initialStones)

static func hand_card_index(state: Dictionary, hand_card_id: Variant) -> int:
	if typeof(hand_card_id) not in [TYPE_INT, TYPE_FLOAT]:
		return -1
	for i in range(state.hand.size()):
		if state.hand[i].id == hand_card_id:
			return i
	return -1

static func spend_card(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> String:
	var card: Dictionary = state.hand.pop_at(hand_card_index(state, hand_card_id))
	var spent: Dictionary = {}
	for id in stone_ids:
		spent[float(id)] = true
	state.stones = state.stones.filter(func(stone): return not spent.has(float(stone.id)))
	return card.cardId

static func consume_card(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> void:
	state.discard.append(spend_card(state, hand_card_id, stone_ids))
