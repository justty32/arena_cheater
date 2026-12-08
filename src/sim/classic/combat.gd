const Grid = preload("res://src/sim/classic/grid.gd")
const Units = preload("res://src/sim/classic/units.gd")


static func roll_damage(state: Dictionary, source: Dictionary, target: Dictionary, kind: String) -> int:
	var base = 28.0 if kind == "cast" else source.attack * (1.7 if kind == "power" else 1.0)
	var armor = target.armor * 0.3 if kind == "cast" else target.armor
	return maxi(1, floori(base * (0.88 + Units.random(state) * 0.24) - armor + 0.5))


static func apply_damage(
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
	Units.add_event(state, {
		"kind": kind,
		"text": "%s%s%s，造成 %s 傷害。" % [source.name, verb, target.name, Units.format_amount(actual_damage)],
		"sourceId": source.id, "targetId": target.id, "amount": actual_damage,
	})
	if target.hp <= 0:
		target.action = Units.idle_action()
		Units.add_event(state, {"kind": "death", "text": "%s倒下。" % target.name, "targetId": target.id})


static func launch_projectile(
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
		"duration": minf(0.65, 0.2 + Grid.distance(source, target) * 0.15), "damage": damage,
	})
	state.nextProjectileId += 1
	Units.add_event(state, {
		"kind": "launch", "text": "%s向%s%s。" % [source.name, target.name, verb],
		"sourceId": source.id, "targetId": target.id,
	})


static func advance_projectiles(state: Dictionary) -> void:
	var arrived = []
	var flying = []
	for projectile in state.projectiles:
		var flight_time: float = state.elapsed - projectile.startedAt + Units.EPSILON
		if flight_time >= projectile.duration:
			arrived.push_back(projectile)
		elif flight_time < projectile.duration:
			flying.push_back(projectile)
	state.projectiles = flying
	for projectile in arrived:
		var source = Units.find_unit(state, projectile.sourceId)
		var target = Units.find_unit(state, projectile.targetId)
		if not source.is_empty() and not target.is_empty():
			apply_damage(state, source, target, projectile.attackKind, projectile.damage)
