extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")

const JS_EPSILON = 2.220446049250313e-16

static func hundredths(value: float) -> float:
	var scaled = (value + JS_EPSILON) * 100
	var lower = floorf(scaled)
	return (lower + (1 if scaled - lower >= 0.5 else 0)) / 100.0

static func format_hp(value: float) -> String:
	var result = "%.2f" % maxf(0, hundredths(value))
	return result.trim_suffix("0").trim_suffix("0").trim_suffix(".")

static func arena_log(state: Dictionary, message: String) -> void:
	state.logs.push_front(message)
	if state.logs.size() > 10:
		state.logs.resize(10)

static func effect(state: Dictionary, point: Dictionary, text: String, color: String, kind: String = "hit") -> void:
	state.effects.append({"id": state.nextId, "x": point.x, "y": point.y, "text": text, "color": color, "at": state.time, "kind": kind})
	state.nextId += 1
