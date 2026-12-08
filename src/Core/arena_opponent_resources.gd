extends RefCounted
## Read-only planning. The chosen IDs still go through core payment validation.

static func inventory(stones: Array) -> Dictionary:
	var counts = {}
	for stone in stones:
		counts[stone.color] = counts.get(stone.color, 0) + 1
	return counts

static func missing(cost: Dictionary, counts: Dictionary, total: int) -> int:
	var colored = 0
	var shortage = 0
	for color in cost.colored:
		var required: int = cost.colored[color]
		colored += required
		shortage += maxi(0, required - int(counts.get(color, 0)))
	return maxi(shortage, colored + int(cost.generic) - total)

static func _reserves(engine, session: Dictionary, excluded: int) -> Array:
	var costs = []
	for hand_card in session.hand:
		if hand_card.id != excluded:
			costs.append(engine.cards[hand_card.cardId].cost)
	# Only the revealed top card can be the immediate replacement.
	if session.knownUpcomingCount > 0:
		var known: Array = engine.known_upcoming_cards(session)
		if not known.is_empty():
			costs.append(engine.cards[known.front()].cost)
	return costs

static func _least_needed(stones: Array, counts: Dictionary, costs: Array) -> int:
	# Generic cost is color-neutral. Estimate only the marginal loss of
	# specific colors. Prefer surplus, then the lowest immutable stone ID.
	var best = -1
	var least_loss = INF
	var best_surplus = -1
	for i in range(stones.size()):
		var stone: Dictionary = stones[i]
		var stock: int = counts[stone.color]
		var loss = 0.0
		for cost in costs:
			var required: int = cost.colored.get(stone.color, 0)
			if required >= stock:
				loss += 1.0 / (1 + missing(cost, counts, stones.size()))
		if loss < least_loss or (loss == least_loss and (stock > best_surplus or
				(stock == best_surplus and stone.id < stones[best].id))):
			best = i
			least_loss = loss
			best_surplus = stock
	return best

static func payment(engine, session: Dictionary, hand_card: Dictionary) -> Variant:
	var cost: Dictionary = engine.cards[hand_card.cardId].cost
	var remaining: Array = session.stones.duplicate()
	var counts = inventory(remaining)
	if missing(cost, counts, remaining.size()) > 0:
		return null
	remaining.sort_custom(func(a, b): return a.id < b.id)
	var selected: Array = []
	for color in engine.COLORS:
		var required: int = cost.colored.get(color, 0)
		if required == 0:
			continue
		for stone in remaining.duplicate():
			if stone.color == color:
				selected.append(stone.id)
				remaining.erase(stone)
				counts[color] -= 1
				required -= 1
				if required == 0:
					break
	var reserves = _reserves(engine, session, hand_card.id)
	for i in range(int(cost.generic)):
		var index = _least_needed(remaining, counts, reserves)
		var spent: Dictionary = remaining.pop_at(index)
		selected.append(spent.id)
		counts[spent.color] -= 1
	return selected

static func exchange(engine, session: Dictionary, keep_values: Dictionary) -> Dictionary:
	if session.hand.is_empty() or session.stones.is_empty() or session.time < session.redrawAvailableAt:
		return {}
	var discard: Dictionary = session.hand[0]
	for card in session.hand:
		var value: float = keep_values[card.id]
		if value < keep_values[discard.id] or (value == keep_values[discard.id] and card.id < discard.id):
			discard = card
	var index = _least_needed(session.stones, inventory(session.stones), _reserves(engine, session, discard.id))
	return {"handId": discard.id, "cardId": discard.cardId, "stones": [session.stones[index].id]}
