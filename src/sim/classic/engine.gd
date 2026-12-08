extends RefCounted

const SimBase = preload("res://src/sim/common/sim_base.gd")
const Grid = preload("res://src/sim/classic/grid.gd")
const Units = preload("res://src/sim/classic/units.gd")
const Combat = preload("res://src/sim/classic/combat.gd")
const Brain = preload("res://src/sim/classic/brain.gd")

const BOARD_SIZE = Grid.BOARD_SIZE
const BATTLE_SPEEDS = SimBase.SPEEDS
const TEAM_NAMES = Units.TEAM_NAMES
const ROLE_NAMES = Units.ROLE_NAMES
const DEFAULT_SEED = 20261029
const STEP = SimBase.STEP
const MAX_BATTLE_SECONDS = 180.0
const CHEAT_COST = 35
const CHEAT_HEAL = 28
const CHEAT_STAMINA = 18
const MANA_REGEN = 2
const STAMINA_REGEN = 8
const INFLUENCE_REGEN = 2
const EPSILON = Units.EPSILON


func create_battle(mode: String, seed: float = DEFAULT_SEED) -> Dictionary:
	var normalized_seed = DEFAULT_SEED
	if is_finite(seed):
		normalized_seed = int(fmod(seed, 4294967296.0)) & 0xffffffff
	var state = {
		"mode": mode, "status": "ready", "speed": 1.0, "elapsed": 0.0, "accumulator": 0.0,
		"seed": normalized_seed, "rng": normalized_seed, "units": Units.create_units(mode), "events": [],
		"nextEventId": 1, "projectiles": [], "nextProjectileId": 1, "winner": null,
		"influence": 100.0, "maxInfluence": 100.0, "cheatCount": 0,
	}
	Units.add_event(state, {"kind": "system", "text": "隊伍已就位。選擇你的棋子，準備從場邊介入。"})
	return state


func toggle_battle(state: Dictionary) -> void:
	match state.status:
		"finished":
			return
		"running":
			state.status = "paused"
		_:
			if state.status == "ready":
				Units.add_event(state, {"kind": "system", "text": "開戰！最後站立的陣營獲勝。"})
			state.status = "running"


func set_speed(state: Dictionary, speed: float) -> void:
	state.speed = speed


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
	var target = Units.find_unit(state, target_id)
	if target.is_empty() or target.team != 0 or target.hp <= 0 or target.hp >= target.maxHp:
		return false
	var healed = minf(CHEAT_HEAL, target.maxHp - target.hp)
	target.hp += healed
	target.stamina = minf(target.maxStamina, target.stamina + CHEAT_STAMINA)
	state.influence -= CHEAT_COST
	state.cheatCount += 1
	Units.add_event(state, {
		"kind": "cheat",
		"text": "偷渡藥劑成功！%s恢復 %s 生命與耐力。" % [target.name, Units.format_amount(healed)],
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
		unit.action = Units.idle_action()
	var result = "對戰結束，各陣營未能分出勝負。"
	if state.winner != null:
		result = "%s取得勝利！" % TEAM_NAMES[state.winner]
	Units.add_event(state, {"kind": "system", "text": result})
	return true


func _step_battle(state: Dictionary) -> void:
	if _check_outcome(state):
		return
	state.elapsed = (floori(state.elapsed / STEP + 0.5) + 1) * STEP
	Combat.advance_projectiles(state)
	state.influence = minf(state.maxInfluence, state.influence + INFLUENCE_REGEN * STEP)
	for unit in state.units:
		if unit.hp <= 0:
			continue
		unit.mana = minf(unit.maxMana, unit.mana + MANA_REGEN * STEP)
		unit.stamina = minf(unit.maxStamina, unit.stamina + STAMINA_REGEN * STEP)
		if unit.action.remaining > 0.0:
			unit.action.remaining = maxf(0.0, unit.action.remaining - STEP)
			if unit.action.remaining <= EPSILON:
				Brain.finish_action(state, unit)
		if unit.action.kind == "idle" and unit.action.remaining <= 0.0:
			Brain.choose_action(state, unit)
	_check_outcome(state)
