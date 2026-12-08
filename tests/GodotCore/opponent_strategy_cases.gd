extends SceneTree

const Core = preload("res://src/Core/arena_engine.gd")
const StrategyCases = preload("res://tests/GodotCore/opponent_strategy_scenarios.gd")
const Tactics = preload("res://tests/GodotCore/opponent_strategy_tactics.gd")
const Resources = preload("res://tests/GodotCore/opponent_strategy_resources.gd")
const Replay = preload("res://tests/GodotCore/opponent_strategy_replay.gd")

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL AI strategy: ",label)

func run() -> void:
	if "--self-test-failure" in OS.get_cmdline_user_args():
		check(false,"intentional failure to verify exit status")
	else:
		var engine := Core.new()
		var replay := Replay.new(engine,check)
		var suites: Array = [StrategyCases.new(engine,check)]
		if "--baseline-only" not in OS.get_cmdline_user_args():
			suites.append_array([Tactics.new(engine,check),Resources.new(engine,check),replay])
		for suite in suites:
			for test: Callable in suite.tests():
				var previous: int = failures
				if test.call() != true:
					check(false,"case stopped before completion: " + str(test.get_method()))
				if failures == previous:
					print("PASS AI strategy: ",test.get_method())
		if "--benchmark" in OS.get_cmdline_user_args() and not replay.benchmark():
			check(false,"benchmark stopped before completion")
	print("Opponent strategy: %d checks, %d failures" % [checks,failures])
	quit(1 if failures > 0 or checks == 0 else 0)
