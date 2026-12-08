const Grid = preload("res://src/sim/classic/grid.gd")
const Units = preload("res://src/sim/classic/units.gd")
const Combat = preload("res://src/sim/classic/combat.gd")

const MANA_COST = 26
const STAMINA_COST = 30


static func choose_action(state: Dictionary, unit: Dictionary) -> void:
	var enemies = []
	for other in state.units:
		if other.hp > 0 and other.team != unit.team:
			enemies.push_back(other)
	if enemies.is_empty():
		return
	var offset = floori(Units.random(state) * enemies.size())
	var ordered = []
	for index in range(enemies.size()):
		var enemy: Dictionary = enemies[(index + offset) % enemies.size()]
		ordered.push_back({"target": enemy, "distance": Grid.distance(unit, enemy), "index": index})
	# Preserve the rotated order for equal distances even with Godot's unstable sort.
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.index < b.index if a.distance == b.distance else a.distance < b.distance
	)
	for candidate in ordered:
		var target: Dictionary = candidate.target
		if Grid.can_reach_target(state, unit, target):
			var kind = "attack"
			var duration = 0.65 if unit.role == "guard" else 0.7
			if unit.role == "mage" and unit.mana >= MANA_COST:
				kind = "cast"
				duration = 1.2
				unit.mana -= MANA_COST
			elif unit.role != "mage" and unit.stamina >= STAMINA_COST:
				kind = "power"
				duration = 0.95
				unit.stamina -= STAMINA_COST
			unit.action = {"kind": kind, "duration": duration, "remaining": duration, "targetId": target.id}
			return
		var step = Grid.next_step(state, unit, target)
		if step != null:
			unit.action = {
				"kind": "move", "duration": 0.5, "remaining": 0.5, "fromX": unit.x, "fromY": unit.y,
			}
			unit.x = step.x
			unit.y = step.y
			return
	unit.action = {"kind": "idle", "duration": 0.25, "remaining": 0.25}


static func finish_action(state: Dictionary, unit: Dictionary) -> void:
	var kind: String = unit.action.kind
	if kind == "move" or kind == "recover" or kind == "idle":
		unit.action = Units.idle_action()
		return
	var target = Units.find_unit(state, unit.action.get("targetId"))
	if not target.is_empty() and target.hp > 0 and Grid.can_reach_target(state, unit, target):
		var damage = Combat.roll_damage(state, unit, target, kind)
		if unit.role == "guard":
			Combat.apply_damage(state, unit, target, kind, damage)
		else:
			Combat.launch_projectile(state, unit, target, kind, damage)
	var duration = 0.55
	if kind == "cast":
		duration = 0.8
	elif kind == "power":
		duration = 0.7
	unit.action = {"kind": "recover", "duration": duration, "remaining": duration}
