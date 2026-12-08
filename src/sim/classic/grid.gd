const BOARD_SIZE = 8
const DIRECTIONS = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1),
]


static func distance(a: Dictionary, b: Dictionary) -> float:
	return maxf(absf(a.x - b.x), absf(a.y - b.y))


static func has_line_of_sight(
	state: Dictionary, origin: Dictionary, target: Dictionary, source_id: String
) -> bool:
	var steps = distance(origin, target)
	for index in range(1, ceili(steps)):
		var x = floori(origin.x + (target.x - origin.x) * index / steps + 0.5)
		var y = floori(origin.y + (target.y - origin.y) * index / steps + 0.5)
		for unit in state.units:
			if unit.hp > 0 and unit.id != source_id and unit.id != target.id and unit.x == x and unit.y == y:
				return false
	return true


static func can_reach_target(state: Dictionary, unit: Dictionary, target: Dictionary) -> bool:
	return distance(unit, target) <= unit.range and has_line_of_sight(state, unit, target, unit.id)


static func next_step(state: Dictionary, unit: Dictionary, target: Dictionary) -> Variant:
	var occupied = {}
	for other in state.units:
		if other.hp > 0 and other.id != unit.id:
			occupied[other.y * BOARD_SIZE + other.x] = true
	var visited = {}
	visited[unit.y * BOARD_SIZE + unit.x] = true
	var queue = [{"point": unit, "first": null}]
	var cursor = 0
	while cursor < queue.size():
		var point: Dictionary = queue[cursor].point
		var first: Variant = queue[cursor].first
		cursor += 1
		if first != null and distance(point, target) <= unit.range:
			if has_line_of_sight(state, point, target, unit.id):
				return first
		for direction in DIRECTIONS:
			var x = point.x + direction.x
			var y = point.y + direction.y
			var key = y * BOARD_SIZE + x
			if x < 0 or x >= BOARD_SIZE or y < 0 or y >= BOARD_SIZE:
				continue
			if occupied.has(key) or visited.has(key):
				continue
			visited[key] = true
			var next = {"x": x, "y": y}
			queue.push_back({"point": next, "first": next if first == null else first})
	return null
