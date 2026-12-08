extends SceneTree
## Windows headless strategy evaluation, driven only through public core APIs.

const Core = preload("res://src/Core/arena_engine.gd")
const Observe = preload("res://tests/GodotCore/opponent_evaluation_observer.gd")
const SEEDS = [1, 2, 7, 42, 99, 2026, 73021, 73022, 81203, 195101, 20261029, 4294967295]
const CONFIGS = [[0, "normal"], [3, "normal"], [3, "hard"], [6, "normal"], [6, "hard"]]
const MAX_BATCH = 12
const WINDOW_TICKS = 60
const YIELD_MS = 2500
const BUDGET_MS = 80000
const EPSILON = 1e-9
const OUTPUT = "res://.tools/opponent-evaluation"

var core = Core.new()
var observer = Observe.new(core)
var started_ms: int
var yielded_ms: int
var failures: Array[String] = []
var active_index: int = -1

func _initialize() -> void:
	# Yielding should not impose the player's rendering FPS cap on this benchmark.
	Engine.max_fps = 0
	call_deferred("_run")

func _process(_delta: float) -> bool:
	if started_ms > 0 and Time.get_ticks_msec() - started_ms > BUDGET_MS + 5000:
		printerr("Opponent evaluation watchdog: stopped at matrix index ", active_index)
		quit(1)
	return false

func _options() -> Dictionary:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var options = {"offset": 0, "count": MAX_BATCH, "label": "baseline"}
	var index: int = 0
	while index < args.size():
		var pair: PackedStringArray = args[index].split("=", true, 1)
		var name: String = pair[0].trim_prefix("--")
		if not pair[0].begins_with("--") or not options.has(name):
			return {}
		var value: String = ""
		if pair.size() == 2:
			value = pair[1]
		elif index + 1 < args.size():
			index += 1
			value = args[index]
		if name == "label":
			var safe = RegEx.new()
			safe.compile("^[A-Za-z0-9][A-Za-z0-9_-]{0,31}$")
			if safe.search(value) == null:
				return {}
			options[name] = value
		elif value.is_valid_int():
			options[name] = value.to_int()
		else:
			return {}
		index += 1
	if options.offset < 0 or options.count < 1 or options.count > MAX_BATCH 			or options.offset + options.count > SEEDS.size() * CONFIGS.size():
		return {}
	return options

func _run() -> void:
	started_ms = Time.get_ticks_msec()
	yielded_ms = started_ms
	var options: Dictionary = _options()
	if options.is_empty():
		printerr("Use --offset 0..59 --count 1..12 --label <label> within the 60-match matrix.")
		quit(1)
		return
	var cases: Array = []
	for index in range(options.offset, options.offset + options.count):
		active_index = index
		if _budget_exhausted():
			failures.append("Batch wall-clock budget exhausted before matrix index %d" % index)
			break
		var record = await _match(index)
		if not record is Dictionary:
			failures.append("Match stopped before producing evidence at matrix index %d" % index)
			break
		cases.append(record)
		print("match %d seed=%d %d/%s status=%s time=%.2f casts=%d draws=%d noAction=%d" % [
			index, record.seed, record.opponentCount, record.difficulty, record.status, record.simSeconds,
			record.totals.casts, record.totals.redraws, record.totals.noAction])
		if not record.errors.is_empty():
			failures.append("matrix %d: %s" % [index, "; ".join(record.errors)])
		await process_frame

	var report = {"schema_version": 1, "matrix": {"seeds": SEEDS, "configurations": CONFIGS,
			"support": "same fighter for all configurations of each seed; rotates through the seven entry IDs",
			"player_commands": 0, "total_matches": SEEDS.size() * CONFIGS.size()},
		"environment": {"os": OS.get_name(), "display": DisplayServer.get_name(),
			"engine": Engine.get_version_info().string, "window_ticks_cap": WINDOW_TICKS,
			"tick_seconds": core.STEP},
		"batch": options, "matches": cases, "summary": observer.summarize(cases),
		"wall_ms": Time.get_ticks_msec() - started_ms, "errors": failures}
	if cases.size() != options.count and failures.is_empty():
		failures.append("Incomplete batch")
	var path: String = _save(options, report)
	if path.is_empty():
		failures.append("Cannot write evaluation JSON")
	print(JSON.stringify({"matches": cases.size(), "requested": options.count, "wall_ms": report.wall_ms,
		"report": path, "summary": report.summary, "errors": failures}))
	quit(0 if failures.is_empty() else 1)

func _budget_exhausted() -> bool:
	return Time.get_ticks_msec() - started_ms >= BUDGET_MS

func _match(index: int):
	@warning_ignore("integer_division")
	var seed_index: int = index / CONFIGS.size()
	var seed: int = SEEDS[seed_index]
	var config: Array = CONFIGS[index % CONFIGS.size()]
	var state: Dictionary = core.create_arena(seed)
	var support: String = state.fighters[seed_index % state.fighters.size()].id
	var opening: Dictionary = observer.player_snapshot(state)
	var options = {"supportedId": support, "opponentCount": config[0], "difficulty": config[1]}
	var record = {"index": index, "seed": seed, "opponentCount": config[0], "difficulty": config[1],
		"playerSupport": support, "status": "invalid", "simSeconds": 0.0, "winnerId": null,
		"opponents": [], "errors": [], "totals": observer.empty_counts()}
	if not core.configure_match(state, options):
		record.errors.append("configure_match rejected published configuration")
		return record
	if observer.player_snapshot(state) != opening:
		record.errors.append("configure_match changed player opening resources")
	var fighters: Dictionary = {}
	for fighter in state.fighters:
		fighters[fighter.id] = fighter
	var tracked: Dictionary = {}
	var supporters: Dictionary = {}
	supporters[support] = true
	for actor in state.get("opponents", []):
		if not fighters.has(actor.supportedId) or supporters.has(actor.supportedId):
			record.errors.append("invalid or duplicate supporter assignment: " + actor.id)
		supporters[actor.supportedId] = true
		tracked[actor.id] = observer.new_actor(actor)
	if tracked.size() != config[0]:
		record.errors.append("incorrect number of opponent actors")
	var windows_usec: Array[int] = []
	var decision_ticks_usec: Array[int] = []
	var due_by_actor_count: Dictionary = {}
	var advance_usec: int = 0
	var max_sim_seconds: float = core.balance.matchDuration + 20.0
	var window_ticks: int = 0
	var window_usec: int = 0
	var next_slice: float = 3.0
	core.toggle_arena(state)

	while state.status == "running" and state.time < max_sim_seconds and not _budget_exhausted():
		var before: float = state.time
		var ticks: int = WINDOW_TICKS - window_ticks
		var due_next: Array = []
		if not tracked.is_empty() and not core.is_resolving_arena(state):
			for actor in state.opponents:
				if fighters[actor.supportedId].hp <= 0:
					continue
				var to_due: int = maxi(1, ceili((actor.nextActionAt - before - EPSILON) / core.STEP))
				if to_due == 1:
					due_next.append(observer.before_decision(actor))
				else:
					ticks = mini(ticks, to_due - 1)
		if not due_next.is_empty():
			ticks = 1
		var begin: int = Time.get_ticks_usec()
		core.advance_arena(state, ticks * core.STEP)
		var elapsed: int = Time.get_ticks_usec() - begin
		if state.time <= before:
			record.errors.append("running simulation stopped advancing")
			break
		advance_usec += elapsed
		window_usec += elapsed
		window_ticks += roundi((state.time - before) / core.STEP)
		if window_ticks >= WINDOW_TICKS:
			windows_usec.append(window_usec)
			window_usec = 0
			window_ticks = 0
		if not due_next.is_empty():
			decision_ticks_usec.append(elapsed)
			var concurrency: String = str(due_next.size())
			if not due_by_actor_count.has(concurrency):
				due_by_actor_count[concurrency] = []
			due_by_actor_count[concurrency].append(elapsed)
			observer.observe_due(due_next, state, fighters, tracked)
		if state.time >= next_slice or Time.get_ticks_msec() - yielded_ms >= YIELD_MS:
			next_slice = state.time + 3.0
			await process_frame
			yielded_ms = Time.get_ticks_msec()

	record.status = state.status
	record.simSeconds = state.time
	record.winnerId = state.get("winnerId")
	record.resultReason = state.get("resultReason")
	record.winningSupporters = []
	if record.winnerId == support:
		record.winningSupporters.append("player")
	for actor in state.opponents:
		var sample: Dictionary = tracked[actor.id]
		sample.supportSurvived = fighters[actor.supportedId].hp > 0
		sample.supportKillRewardStones = actor.supportKillRewardStones
		sample.unseenLastAction = actor.lastAction.get("time") != sample.lastObservedAt
		if sample.unseenLastAction:
			record.errors.append("missed lastAction for " + actor.id)
		if record.winnerId == actor.supportedId:
			record.winningSupporters.append(actor.id)
		record.opponents.append(sample)
		observer.add_counts(record.totals, sample.counts)
	record.playerRewardStones = state.supportKillRewardStones
	record.playerResourcesValid = observer.player_resources_intact(opening, state)
	if not record.playerResourcesValid:
		record.errors.append("idle player resources changed outside kill rewards")
	if state.status != "finished":
		record.errors.append("match did not finish within its limits")
	record.timing = {"window_2s_us": observer.latency(windows_usec),
		"due_tick_us": observer.latency(decision_ticks_usec), "partial_window_ticks": window_ticks,
		"due_tick_by_actors_us": {}, "advance_total_us": advance_usec}
	for count in due_by_actor_count:
		record.timing.due_tick_by_actors_us[count] = observer.latency(due_by_actor_count[count])
	return record

func _save(options: Dictionary, report: Dictionary) -> String:
	var directory: String = ProjectSettings.globalize_path(OUTPUT)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return ""
	var stamp: String = Time.get_datetime_string_from_system(true).replace(":", "-")
	var filename: String = "%s-%02d-%02d-%s-%d.json" % [
		options.label, options.offset, options.count, stamp, OS.get_process_id()]
	var path: String = OUTPUT.path_join(filename)
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(JSON.stringify(report, "  ", true, true) + "\n")
	file.flush()
	return path if file.get_error() == OK else ""
