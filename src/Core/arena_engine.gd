extends "res://src/Core/arena_opponents.gd"

const STEP = 1.0 / 30.0
const SPECIES = [
	["wolf", "灰牙・狼鬥士", "#75b6c7"], ["bear", "鐵掌・熊鬥士", "#c9956c"],
	["elephant", "碎岩・象鬥士", "#a2a6bc"], ["bull", "赤角・牛鬥士", "#bd7773"],
	["porcupine", "棘背・豪豬鬥士", "#bca96f"], ["snake", "青鱗・蛇鬥士", "#86b18b"],
	["deer", "暮枝・鹿鬥士", "#d3b58f"],
]

func create_arena(seed_value: Variant = 73021) -> Dictionary:
	if balance.is_empty():
		return {}
	# JS keeps the original Number in state.seed, but both RNG streams use ToUint32.
	var seed_number: float = float(seed_value)
	var seed_bits: int = int(fmod(seed_number, 4294967296.0)) & 0xffffffff if is_finite(seed_number) else 0
	var entry = {"randomState": seed_bits}
	var gates = [1, 2, 3, 4, 5, 6, 7]
	for i in range(gates.size() - 1, 0, -1):
		var j = floori(random(entry) * (i + 1))
		var gate = gates[i]
		gates[i] = gates[j]
		gates[j] = gate
	var fighters: Array = []
	for i in range(SPECIES.size()):
		var spec: Array = SPECIES[i]
		var kind: String = spec[0]
		var hp: float = balance[kind + "Hp"]
		var stamina: float = balance[kind + "Stamina"]
		var angle: float = -PI / 2.0 + gates[i] * PI / 4.0
		fighters.append({"id": "fighter-%d" % i, "species": kind, "name": spec[1], "color": spec[2],
			"hp": hp, "maxHp": hp, "stamina": stamina, "baseMaxStamina": stamina, "maxStamina": stamina,
			"speed": balance[kind + "Speed"], "attack": balance[kind + "Attack"], "radius": balance[kind + "Radius"],
			"x": cos(angle) * balance.entryRadius, "y": sin(angle) * balance.entryRadius, "facing": angle + PI,
			"weapon": "fists", "shield": false, "pose": "idle", "poseUntil": 0.0, "lastAttack": -10.0,
			"lastMoved": -10.0, "nextAttack": random(entry) * balance.entryAttackJitter, "buffs": [],
			"ammo": 0, "durability": 0, "parryUntil": 0.0, "nextParry": 0.0})
	var state = {"seed": seed_value, "time": 0.0, "accumulator": 0.0, "status": "ready", "speed": 1.0,
		"fighters": fighters, "items": [], "traps": [], "arrows": [], "effects": [],
		"logs": ["七位鬥士已入場。選擇你的支持者，準備暗中出手。"], "hand": [], "stones": [],
		"randomState": seed_bits ^ 0x9e3779b9, "deck": [], "discard": [],
		"redrawAvailableAt": 0.0, "knownUpcomingCount": 0, "supportedId": fighters[0].id,
		"supportKillRewardStones": 0, "nextId": 1}
	initialize_cards(state)
	return state

func toggle_arena(state: Dictionary) -> void:
	if state.status != "finished" and state.get("pendingDeliberation") == null:
		state.status = "paused" if state.status == "running" else "running"

func advance_arena(state: Dictionary, elapsed_seconds: float) -> void:
	if state.status != "running" or not is_finite(elapsed_seconds) or elapsed_seconds <= 0 or not is_finite(state.speed) or state.speed <= 0:
		return
	state.accumulator += elapsed_seconds * state.speed
	while state.accumulator + 1e-9 >= STEP and state.status == "running":
		state.accumulator = maxf(0, state.accumulator - STEP)
		_step(state)
	if state.status == "finished":
		state.accumulator = 0.0

func _step(state: Dictionary) -> void:
	var started_at: float = state.time
	state.time += STEP
	advance_items(state, STEP)
	advance_arrows(state, STEP)
	advance_dung_damage(state)
	var may_act = not is_resolving_arena(state)
	var positions = trap_movement_start(state, started_at) if may_act and not state.traps.is_empty() else null
	for fighter in state.fighters:
		if may_act:
			act(state, fighter, STEP)
		else:
			sync_stamina(fighter, state.time)
			advance_control(state, fighter)
			if fighter.pose == "attack":
				fighter.pose = "idle"
	separate_fighters(state)
	if may_act and not state.traps.is_empty():
		advance_traps(state, started_at, positions)
	if not state.get("opponents", []).is_empty():
		advance_opponents(state)
	state.effects = state.effects.filter(func(e): return state.time - e.at < 1.8)
	var alive: Array = state.fighters.filter(func(f): return f.hp > 0)
	if (not may_act or alive.size() <= 1) and not state.traps.is_empty():
		state.traps = []
	if alive.size() > 1 and state.time < balance.matchDuration:
		return
	if state.arrows.is_empty() and state.items.all(func(item): return item.landed) and not has_pending_dung_damage(state):
		_finish(state, alive)

func _compare_hp(a: Dictionary, b: Dictionary) -> int:
	return roundi(a.hp * 100) * roundi(b.maxHp * 100) - roundi(b.hp * 100) * roundi(a.maxHp * 100)

func _finish(state: Dictionary, alive: Array) -> void:
	state.status = "finished"
	var leaders = alive
	if alive.size() > 1:
		var best: Dictionary = alive[0]
		for fighter in alive:
			if _compare_hp(fighter, best) > 0:
				best = fighter
		leaders = alive.filter(func(f): return _compare_hp(f, best) == 0)
	if leaders.size() != 1:
		state.erase("winnerId")
		state.resultReason = "draw"
		arena_log(state, "時限裁決：最高剩餘生命比例同分，本場平局" if alive.size() > 1 else "本場平局")
	else:
		var winner: Dictionary = leaders[0]
		state.winnerId = winner.id
		state.resultReason = "last-survivor" if alive.size() == 1 else "hp-ratio"
		arena_log(state, winner.name + " 贏得競技場！" if alive.size() == 1 else "時限裁決：剩餘生命比例最高，%s 勝出" % winner.name)
