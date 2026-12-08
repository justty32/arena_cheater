extends RefCounted

const BOARD_SIZE = 8
const BATTLE_SPEEDS = [0.25, 0.5, 1.0, 2.0, 3.0]
const TEAM_NAMES = ["翠綠旗", "赤焰旗", "蒼藍旗", "紫羅旗"]
const ROLE_NAMES = {"guard": "衛士", "ranger": "遊俠", "mage": "法師"}
const DEFAULT_SEED = 20261029
const STEP = 1.0 / 30.0
const MAX_BATTLE_SECONDS = 180.0
const CHEAT_COST = 35
const CHEAT_HEAL = 28
const CHEAT_STAMINA = 18
const MANA_REGEN = 2
const STAMINA_REGEN = 8
const INFLUENCE_REGEN = 2
const MANA_COST = 26
const STAMINA_COST = 30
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
const DIRECTIONS = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1),
]


func create_battle(mode: String, seed: float = DEFAULT_SEED) -> Dictionary:
	var normalized_seed = DEFAULT_SEED
	if is_finite(seed):
		normalized_seed = int(fmod(seed, 4294967296.0)) & 0xffffffff
	var state = {
		"mode": mode, "status": "ready", "speed": 1.0, "elapsed": 0.0, "accumulator": 0.0,
		"seed": normalized_seed, "rng": normalized_seed, "units": create_units(mode), "events": [],
		"nextEventId": 1, "projectiles": [], "nextProjectileId": 1, "winner": null,
		"influence": 100.0, "maxInfluence": 100.0, "cheatCount": 0,
	}
	add_event(state, {"kind": "system", "text": "隊伍已就位。選擇你的棋子，準備從場邊介入。"})
	return state


func toggle_battle(state: Dictionary) -> void:
	match state.status:
		"finished":
			return
		"running":
			state.status = "paused"
		_:
			if state.status == "ready":
				add_event(state, {"kind": "system", "text": "開戰！最後站立的陣營獲勝。"})
			state.status = "running"


func advance_battle(state: Dictionary, real_seconds: float) -> void:
	if state.status != "running" or not is_finite(real_seconds) or real_seconds <= 0.0:
		return
	state.accumulator += real_seconds * state.speed
	while state.accumulator + EPSILON >= STEP and state.status == "running":
		state.accumulator = maxf(0.0, state.accumulator - STEP)
		_step_battle(state)


func use_cheat(state: Dictionary, target_id: String) -> bool:
	if state.status != "running" or state.influence < CHEAT_COST:
		return false
	var target = _find_unit(state, target_id)
	if target.is_empty() or target.team != 0 or target.hp <= 0 or target.hp >= target.maxHp:
		return false
	var healed = minf(CHEAT_HEAL, target.maxHp - target.hp)
	target.hp += healed
	target.stamina = minf(target.maxStamina, target.stamina + CHEAT_STAMINA)
	state.influence -= CHEAT_COST
	state.cheatCount += 1
	add_event(state, {
		"kind": "cheat",
		"text": "偷渡藥劑成功！%s恢復 %s 生命與耐力。" % [target.name, _format_amount(healed)],
		"targetId": target.id, "amount": healed,
	})
	return true


func _check_outcome(state: Dictionary) -> bool:
	var teams = {}
	for unit in state.units:
		if unit.hp > 0:
			teams[unit.team] = true
	if (teams.size() > 1 or not state.projectiles.is_empty()) and state.elapsed < MAX_BATTLE_SECONDS:
		return false
	state.status = "finished"
	state.winner = teams.keys()[0] if teams.size() == 1 else null
	state.accumulator = 0.0
	state.projectiles = []
	for unit in state.units:
		unit.action = idle_action()
	var result = "對戰結束，各陣營未能分出勝負。"
	if state.winner != null:
		result = "%s取得勝利！" % TEAM_NAMES[state.winner]
	add_event(state, {"kind": "system", "text": result})
	return true


func _step_battle(state: Dictionary) -> void:
	if _check_outcome(state):
		return
	state.elapsed = (floori(state.elapsed / STEP + 0.5) + 1) * STEP
	advance_projectiles(state)
	state.influence = minf(state.maxInfluence, state.influence + INFLUENCE_REGEN * STEP)
	for unit in state.units:
		if unit.hp <= 0:
			continue
		unit.mana = minf(unit.maxMana, unit.mana + MANA_REGEN * STEP)
		unit.stamina = minf(unit.maxStamina, unit.stamina + STAMINA_REGEN * STEP)
		if unit.action.remaining > 0.0:
			unit.action.remaining = maxf(0.0, unit.action.remaining - STEP)
			if unit.action.remaining <= EPSILON:
				finish_action(state, unit)
		if unit.action.kind == "idle" and unit.action.remaining <= 0.0:
			choose_action(state, unit)
	_check_outcome(state)


func idle_action() -> Dictionary:
	return {"kind": "idle", "duration": 0.0, "remaining": 0.0}


func random(state: Dictionary) -> float:
	state.rng = (1664525 * state.rng + 1013904223) & 0xffffffff
	return state.rng / 4294967296.0


func add_event(state: Dictionary, event: Dictionary) -> void:
	var entry = event.duplicate()
	entry.id = state.nextEventId
	entry.time = state.elapsed
	state.nextEventId += 1
	state.events.push_back(entry)
	while state.events.size() > 50:
		state.events.pop_front()


func create_units(mode: String) -> Array:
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


func _find_unit(state: Dictionary, unit_id: Variant) -> Dictionary:
	for unit in state.units:
		if unit.id == unit_id:
			return unit
	return {}


func choose_action(state: Dictionary, unit: Dictionary) -> void:
	var enemies = []
	for other in state.units:
		if other.hp > 0 and other.team != unit.team:
			enemies.push_back(other)
	if enemies.is_empty():
		return
	var offset = floori(random(state) * enemies.size())
	var ordered = []
	for index in range(enemies.size()):
		var enemy: Dictionary = enemies[(index + offset) % enemies.size()]
		ordered.push_back({"target": enemy, "distance": distance(unit, enemy), "index": index})
	# Preserve the rotated order for equal distances even with Godot's unstable sort.
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.index < b.index if a.distance == b.distance else a.distance < b.distance
	)
	for candidate in ordered:
		var target: Dictionary = candidate.target
		if can_reach_target(state, unit, target):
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
		var step = next_step(state, unit, target)
		if step != null:
			unit.action = {
				"kind": "move", "duration": 0.5, "remaining": 0.5, "fromX": unit.x, "fromY": unit.y,
			}
			unit.x = step.x
			unit.y = step.y
			return
	unit.action = {"kind": "idle", "duration": 0.25, "remaining": 0.25}


func finish_action(state: Dictionary, unit: Dictionary) -> void:
	var kind: String = unit.action.kind
	if kind == "move" or kind == "recover" or kind == "idle":
		unit.action = idle_action()
		return
	var target = _find_unit(state, unit.action.get("targetId"))
	if not target.is_empty() and target.hp > 0 and can_reach_target(state, unit, target):
		var damage = roll_damage(state, unit, target, kind)
		if unit.role == "guard":
			apply_damage(state, unit, target, kind, damage)
		else:
			launch_projectile(state, unit, target, kind, damage)
	var duration = 0.55
	if kind == "cast":
		duration = 0.8
	elif kind == "power":
		duration = 0.7
	unit.action = {"kind": "recover", "duration": duration, "remaining": duration}


func roll_damage(state: Dictionary, source: Dictionary, target: Dictionary, kind: String) -> int:
	var base = 28.0 if kind == "cast" else source.attack * (1.7 if kind == "power" else 1.0)
	var armor = target.armor * 0.3 if kind == "cast" else target.armor
	return maxi(1, floori(base * (0.88 + random(state) * 0.24) - armor + 0.5))


func apply_damage(
	state: Dictionary, source: Dictionary, target: Dictionary, kind: String, damage: float
) -> void:
	if target.hp <= 0:
		return
	var actual_damage = minf(target.hp, damage)
	target.hp -= actual_damage
	target.hitUntil = state.elapsed + 0.35
	var verb = "揮劍擊中"
	if kind == "cast":
		verb = "的火球擊中"
	elif kind == "power":
		verb = "使出武技擊中"
	elif source.role == "ranger":
		verb = "的箭矢擊中"
	elif source.role == "mage":
		verb = "的魔力彈擊中"
	add_event(state, {
		"kind": kind,
		"text": "%s%s%s，造成 %s 傷害。" % [source.name, verb, target.name, _format_amount(actual_damage)],
		"sourceId": source.id, "targetId": target.id, "amount": actual_damage,
	})
	if target.hp <= 0:
		target.action = idle_action()
		add_event(state, {"kind": "death", "text": "%s倒下。" % target.name, "targetId": target.id})


func launch_projectile(
	state: Dictionary, source: Dictionary, target: Dictionary, kind: String, damage: float
) -> void:
	var projectile_kind = "bolt"
	var verb = "發射魔力彈"
	if source.role == "ranger":
		projectile_kind = "arrow"
		verb = "射出箭矢"
	elif kind == "cast":
		projectile_kind = "fireball"
		verb = "施放火球"
	state.projectiles.push_back({
		"id": state.nextProjectileId, "kind": projectile_kind, "attackKind": kind,
		"sourceId": source.id, "targetId": target.id, "fromX": source.x, "fromY": source.y,
		"toX": target.x, "toY": target.y, "startedAt": state.elapsed,
		"duration": minf(0.65, 0.2 + distance(source, target) * 0.15), "damage": damage,
	})
	state.nextProjectileId += 1
	add_event(state, {
		"kind": "launch", "text": "%s向%s%s。" % [source.name, target.name, verb],
		"sourceId": source.id, "targetId": target.id,
	})


func advance_projectiles(state: Dictionary) -> void:
	var arrived = []
	var flying = []
	for projectile in state.projectiles:
		var flight_time: float = state.elapsed - projectile.startedAt + EPSILON
		if flight_time >= projectile.duration:
			arrived.push_back(projectile)
		elif flight_time < projectile.duration:
			flying.push_back(projectile)
	state.projectiles = flying
	for projectile in arrived:
		var source = _find_unit(state, projectile.sourceId)
		var target = _find_unit(state, projectile.targetId)
		if not source.is_empty() and not target.is_empty():
			apply_damage(state, source, target, projectile.attackKind, projectile.damage)


func distance(a: Dictionary, b: Dictionary) -> float:
	return maxf(absf(a.x - b.x), absf(a.y - b.y))


func has_line_of_sight(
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


func can_reach_target(state: Dictionary, unit: Dictionary, target: Dictionary) -> bool:
	return distance(unit, target) <= unit.range and has_line_of_sight(state, unit, target, unit.id)


func next_step(state: Dictionary, unit: Dictionary, target: Dictionary) -> Variant:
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


func _format_amount(amount: float) -> String:
	if amount == floorf(amount):
		return str(int(amount))
	return str(amount)
