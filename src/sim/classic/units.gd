const SimBase = preload("res://src/sim/common/sim_base.gd")

const TEAM_NAMES = ["翠綠旗", "赤焰旗", "蒼藍旗", "紫羅旗"]
const ROLE_NAMES = {"guard": "衛士", "ranger": "遊俠", "mage": "法師"}
const EPSILON = 1e-9

const STATS = {
	"guard": {"hp": 220, "mana": 30, "attack": 16, "armor": 4, "range": 1},
	"ranger": {"hp": 160, "mana": 45, "attack": 13, "armor": 2, "range": 3},
	"mage": {"hp": 145, "mana": 80, "attack": 9, "armor": 1, "range": 3},
}
const DUEL_POSITIONS = [
	[Vector2i(3, 2), Vector2i(2, 1), Vector2i(4, 1)],
	[Vector2i(4, 5), Vector2i(5, 6), Vector2i(3, 6)],
]
const MELEE_POSITIONS = [
	[Vector2i(2, 2), Vector2i(1, 1), Vector2i(2, 0)],
	[Vector2i(5, 5), Vector2i(6, 6), Vector2i(5, 7)],
	[Vector2i(5, 2), Vector2i(6, 1), Vector2i(7, 2)],
	[Vector2i(2, 5), Vector2i(1, 6), Vector2i(0, 5)],
]


static func idle_action() -> Dictionary:
	return {"kind": "idle", "duration": 0.0, "remaining": 0.0}


static func random(state: Dictionary) -> float:
	state.rng = SimBase.next_uint(state.rng)
	return state.rng / 4294967296.0


static func add_event(state: Dictionary, event: Dictionary) -> void:
	var entry = event.duplicate()
	entry.id = state.nextEventId
	entry.time = state.elapsed
	state.nextEventId += 1
	state.events.push_back(entry)
	while state.events.size() > 50:
		state.events.pop_front()


static func create_units(mode: String) -> Array:
	var positions = DUEL_POSITIONS if mode == "duel" else MELEE_POSITIONS
	var roles = ["guard", "ranger", "mage"]
	var units = []
	for team in range(positions.size()):
		for index in range(roles.size()):
			var role: String = roles[index]
			var stats: Dictionary = STATS[role]
			var point: Vector2i = positions[team][index]
			units.push_back({
				"id": "team-%d-%s" % [team, role],
				"name": "%s・%s" % [TEAM_NAMES[team], ROLE_NAMES[role]],
				"team": team, "role": role, "x": point.x, "y": point.y,
				"hp": stats.hp, "maxHp": stats.hp, "mana": stats.mana, "maxMana": stats.mana,
				"stamina": 70.0, "maxStamina": 70.0, "attack": stats.attack,
				"armor": stats.armor, "range": stats.range, "action": idle_action(), "hitUntil": 0.0,
			})
	return units


static func find_unit(state: Dictionary, unit_id: Variant) -> Dictionary:
	for unit in state.units:
		if unit.id == unit_id:
			return unit
	return {}


static func format_amount(amount: float) -> String:
	if amount == floorf(amount):
		return str(int(amount))
	return str(amount)
