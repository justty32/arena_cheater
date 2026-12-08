extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const SimBase = preload("res://src/sim/common/sim_base.gd")

const COLORS = ["yellow", "blue", "green", "black", "red"]

static func random(state: Dictionary) -> float:
	state.randomState = SimBase.next_uint(state.randomState)
	return state.randomState / 4294967296.0

static func draw_stones(state: Dictionary, count: int) -> void:
	for i in range(count):
		state.stones.append({"id": state.nextId, "color": COLORS[floori(random(state) * COLORS.size())]})
		state.nextId += 1

static func find_payment(state: Dictionary, cost: Dictionary) -> Variant:
	var selected: Array = []
	for color in COLORS:
		var remaining: int = cost.colored.get(color, 0)
		for stone in state.stones:
			if remaining == 0:
				break
			if stone.color == color:
				selected.append(stone.id)
				remaining -= 1
		if remaining != 0:
			return null
	var remaining_generic: int = cost.generic
	for stone in state.stones:
		if remaining_generic == 0:
			break
		if not selected.has(stone.id):
			selected.append(stone.id)
			remaining_generic -= 1
	return selected if remaining_generic == 0 else null

static func payment_status(state: Dictionary, cost: Dictionary, stone_ids: Array) -> Dictionary:
	var ids: Dictionary = {}
	for id in stone_ids:
		ids[float(id) if id is int else id] = true
	var stones: Array = state.stones.filter(func(stone): return ids.has(float(stone.id)))
	var invalid_selection = ids.size() != stone_ids.size() or stones.size() != ids.size()
	var missing_colors: Dictionary = {}
	var colored_count = 0
	var matched = 0
	for color in COLORS:
		var required: int = cost.colored.get(color, 0)
		var available = 0
		for stone in stones:
			if stone.color == color:
				available += 1
		colored_count += required
		matched += mini(required, available)
		if available < required:
			missing_colors[color] = required - available
	var unallocated = stones.size() - matched
	var missing_generic = maxi(0, cost.generic - unallocated)
	var excess_count = maxi(0, unallocated - cost.generic)
	return {
		"valid": not invalid_selection and missing_colors.is_empty() and missing_generic == 0 and excess_count == 0,
		"selectedCount": stone_ids.size(), "requiredCount": cost.generic + colored_count,
		"missingColors": missing_colors, "missingGeneric": missing_generic,
		"excessCount": excess_count, "invalidSelection": invalid_selection,
	}

static func can_pay_cost(state: Dictionary, cost: Dictionary, stone_ids: Array) -> bool:
	return payment_status(state, cost, stone_ids).valid
