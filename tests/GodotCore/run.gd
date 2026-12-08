extends SceneTree

const Core = preload("res://src/Core/arena_engine.gd")
const Classic = preload("res://src/Classic/battle_engine.gd")
const Parity = preload("res://tests/GodotCore/parity.gd")
const Snapshots = preload("res://tests/GodotCore/snapshots.gd")
const Cards = preload("res://tests/GodotCore/cards.gd")
const Equipment = preload("res://tests/GodotCore/equipment.gd")
const Effects = preload("res://tests/GodotCore/effects.gd")
const DataCases = preload("res://tests/GodotCore/data.gd")
const Geometry = preload("res://tests/GodotCore/geometry.gd")
const Copy = preload("res://tests/GodotCore/copy.gd")
const TrapLifecycle = preload("res://tests/GodotCore/trap_lifecycle.gd")
const Metadata = preload("res://tests/GodotCore/metadata.gd")
const ResourceEdges = preload("res://tests/GodotCore/resource_edges.gd")
const Timing = preload("res://tests/GodotCore/timing.gd")
const RewardsDung = preload("res://tests/GodotCore/rewards_dung.gd")
const Arena = preload("res://tests/GodotCore/arena.gd")
const ClassicCases = preload("res://tests/GodotCore/classic.gd")

var failures: int = 0
var cases: int = 0
var current_case: String = ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if "--self-test-failure" in OS.get_cmdline_user_args():
		current_case = "runner_self_test"
		check(false, "Intentional failure to verify the exit status")
		quit(1 if failures > 0 else 0)
		return
	var core = Core.new()
	var classic = Classic.new()
	var suites: Array = [
		Snapshots.new(core, self), DataCases.new(core, self), Metadata.new(core, self),
		Copy.new(core, self), Cards.new(core, self), ResourceEdges.new(core, self),
		Arena.new(core, self), Timing.new(core, self), TrapLifecycle.new(core, self),
		Effects.new(core, self), RewardsDung.new(core, self), Geometry.new(core, self),
		Equipment.new(core, self), ClassicCases.new(classic, self), Parity.new(core, classic, self),
	]
	for suite in suites:
		for test in suite.tests():
			current_case = str(test.get_method())
			cases += 1
			var before = failures
			if test.call() != true and failures == before:
				check(false, "Case stopped before returning")
			if failures == before:
				print("PASS ", current_case)
	print("%d cases, %d failed assertions" % [cases, failures])
	quit(1 if failures > 0 or cases == 0 else 0)

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", current_case, " — ", message)

func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [message, str(expected), str(actual)])

func near(actual: float, expected: float, message: String, epsilon: float = 1e-9) -> void:
	check(absf(actual - expected) <= epsilon, "%s (expected %.15f, got %.15f)" % [message, expected, actual])

func load_fixture(path: String) -> Dictionary:
	var parser = JSON.new()
	var result = parser.parse(FileAccess.get_file_as_string(path))
	if result != OK or not parser.data is Dictionary:
		check(false, "Cannot decode %s at line %d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return {}
	return parser.data

func deep_equal(actual: Variant, expected: Variant, path: String, epsilon: float = 1e-7) -> bool:
	var difference: String = _difference(actual, expected, path, epsilon)
	check(difference.is_empty(), difference)
	return difference.is_empty()

func _difference(actual: Variant, expected: Variant, path: String, epsilon: float) -> String:
	if expected is Dictionary and expected.size() == 1 and expected.has("$number"):
		if actual is float:
			match expected["$number"]:
				"Infinity":
					if actual == INF:
						return ""
				"-Infinity":
					if actual == -INF:
						return ""
				"NaN":
					if is_nan(actual):
						return ""
		return "%s expected %s, got %s" % [path, expected["$number"], str(actual)]
	if expected is Dictionary and actual is Dictionary:
		for key in expected:
			var child: String = path + "/" + str(key)
			if not actual.has(key) and expected[key] != null:
				return child + " missing"
			var mismatch: String = _difference(actual.get(key), expected[key], child, epsilon)
			if not mismatch.is_empty():
				return mismatch
		for key in actual:
			if not expected.has(key) and actual[key] != null:
				return path + "/" + str(key) + " unexpected"
	elif expected is Array and actual is Array:
		if actual.size() != expected.size():
			return "%s expected length %d, got %d" % [path, expected.size(), actual.size()]
		for index in range(expected.size()):
			var mismatch: String = _difference(actual[index], expected[index], "%s[%d]" % [path, index], epsilon)
			if not mismatch.is_empty():
				return mismatch
	elif (expected is int or expected is float) and (actual is int or actual is float):
		if expected != actual and not absf(float(actual) - float(expected)) <= epsilon:
			return "%s expected %.15f, got %.15f" % [path, expected, actual]
	elif typeof(actual) != typeof(expected) or actual != expected:
		return "%s expected %s, got %s" % [path, str(expected), str(actual)]
	return ""
