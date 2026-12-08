extends RefCounted

const EngineScript = preload("res://src/Classic/battle_engine.gd")
const TEAM_COLORS = [Color("#82bd9b"), Color("#d88e78"), Color("#83b8d3"), Color("#b19acc")]
const RESOURCE_COLORS = [Color("#8bc795"), Color("#8eacff"), Color("#e2bb72")]
const RESOURCE_NAMES = ["生命", "魔力", "耐力"]
const RESOURCE_KEYS = ["hp", "mana", "stamina"]
const RESOURCE_MAX_KEYS = ["maxHp", "maxMana", "maxStamina"]
const ACTIONS = {"idle": "觀察", "move": "移動", "cast": "火球詠唱", "recover": "收招"}

static func prefers_reduced_motion() -> bool:
	if not OS.has_feature("web") or not Engine.has_singleton("JavaScriptBridge"):
		return false
	var bridge = Engine.get_singleton("JavaScriptBridge")
	var window = bridge.call("get_interface", "window")
	if window == null or window.matchMedia == null:
		return false
	return window.matchMedia("(prefers-reduced-motion: reduce)").matches == true

static func format_time(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds / 60.0), floori(seconds) % 60]


static func result_title(state: Dictionary) -> String:
	return "本場平局" if state.winner == null else "%s獲勝" % EngineScript.TEAM_NAMES[state.winner]


static func find_unit(state: Dictionary, id: Variant) -> Dictionary:
	if id != null and id != "":
		for unit: Dictionary in state.units:
			if unit.id == id:
				return unit
	return {}


static func shot_from(state: Dictionary, id: String) -> Dictionary:
	for shot: Dictionary in state.projectiles:
		if shot.sourceId == id:
			return shot
	return {}


static func target_of(state: Dictionary, unit: Dictionary) -> Dictionary:
	var id: Variant = unit.action.get("targetId")
	if id == null or id == "":
		id = shot_from(state, unit.id).get("targetId")
	var target: Dictionary = find_unit(state, id)
	return target if not target.is_empty() and target.hp > 0 else {}


static func center(unit: Dictionary) -> Vector2:
	var destination: Vector2 = Vector2(unit.x, unit.y) + Vector2(0.5, 0.5)
	var action: Dictionary = unit.action
	if action.kind == "move" and action.duration > 0:
		var from_x: Variant = action.get("fromX")
		var from_y: Variant = action.get("fromY")
		if from_x != null and from_y != null:
			var origin: Vector2 = Vector2(from_x, from_y) + Vector2(0.5, 0.5)
			return origin.lerp(destination, action_progress(action))
	return destination


static func action_progress(action: Dictionary) -> float:
	if action.duration <= 0:
		return 1.0
	return clampf(1.0 - action.remaining / action.duration, 0.0, 1.0)


static func action_label(state: Dictionary, unit: Dictionary) -> String:
	if unit.hp <= 0:
		return "倒下"
	match unit.action.kind:
		"attack":
			return "揮擊準備" if unit.role == "guard" else "瞄準"
		"power":
			return "重擊蓄力" if unit.role == "guard" else "強弓蓄力"
		"recover":
			if not shot_from(state, unit.id).is_empty():
				return "出手"
	return ACTIONS.get(unit.action.kind, "")


static func unit_title(unit: Dictionary) -> String:
	return "%s・%s" % [EngineScript.TEAM_NAMES[unit.team], EngineScript.ROLE_NAMES[unit.role]]


static func team_summary(state: Dictionary) -> String:
	var total: Array[int] = [0, 0, 0, 0]
	var alive: Array[int] = [0, 0, 0, 0]
	for unit: Dictionary in state.units:
		total[unit.team] += 1
		if unit.hp > 0:
			alive[unit.team] += 1
	var rows: PackedStringArray = []
	for team in total.size():
		if total[team] > 0:
			var suffix: String = "（友軍）" if team == 0 else ""
			rows.append("%s%s  %d / %d" % [EngineScript.TEAM_NAMES[team], suffix, alive[team], total[team]])
	return "\n".join(rows)


static func cheat_blocker(state: Dictionary, unit: Dictionary) -> String:
	if state.status == "finished":
		return "戰鬥已結束，下一場再找機會。"
	if state.status != "running":
		return "交戰時可支援受傷的翠綠旗友軍。"
	if unit.is_empty() or unit.team != 0:
		return "先選擇一名翠綠旗友軍。"
	if unit.hp <= 0:
		return "這名鬥士已倒下，請選擇其他友軍。"
	if unit.hp >= unit.maxHp:
		return "這名鬥士生命全滿。"
	if state.influence < EngineScript.CHEAT_COST:
		return "影響力不足，等待它慢慢恢復。"
	return ""
