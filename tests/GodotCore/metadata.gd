extends RefCounted

const Catalog = preload("res://src/Core/arena_catalog.gd")
const VALUES_PATH = "res://data/arena-balance.json"
const METADATA_PATH = "res://data/arena-balance-meta.json"
const TS_SCHEMA_PATH = "res://legacy/web/src/arena/shared/balance-schema.ts"
const COLUMNS = ["id", "source_path", "source_locator", "source_revision", "decision", "rationale"]
const DECISIONS = [
	"現值等價抽取，非平衡批准",
	"暫定（2026-11-25 使用者照 main 推薦；待遊戲策劃確認）",
]
const AUTHORING_MARKERS = ["arena-balance-meta", "source_locator", "source_revision", "rationale"]

var engine
var test
var values: Dictionary
var metadata: Dictionary


func _init(core, harness) -> void:
	engine = core
	test = harness
	values = test.load_fixture(VALUES_PATH)
	metadata = test.load_fixture(METADATA_PATH)


func tests() -> Array[Callable]:
	return [
		metadata_stays_out_of_runtime, metadata_matches_schema, metadata_rejects_bad_ids,
		metadata_rejects_invalid_fields, metadata_rejects_malformed_contracts,
		metadata_joins_by_id,
	]


func metadata_stays_out_of_runtime() -> bool:
	var files: Array[String] = _runtime_sources("res://src")
	files.append_array(_runtime_sources("res://legacy/web/src"))
	test.check("res://src/Core/arena_shared.gd" in files, "scans Godot runtime code")
	test.check("res://legacy/web/src/arena/shared/balance.ts" in files, "scans legacy runtime code")
	for path in files:
		var source: String = FileAccess.get_file_as_string(path)
		test.check(not source.is_empty(), "reads runtime source " + path)
		for marker in AUTHORING_MARKERS:
			test.check(not source.contains(marker), "%s contains authoring marker %s" % [path, marker])
	return true


func metadata_matches_schema() -> bool:
	if not _check_baseline():
		return false
	var ts_source: String = FileAccess.get_file_as_string(TS_SCHEMA_PATH)
	var tuple_pattern := RegEx.create_from_string(
		"(?m)^\\s*(\\w+): \\['([^']+)', '([^']+)', '(number|boolean)'\\],"
	)
	var ts_schema: Dictionary = {}
	for entry in tuple_pattern.search_all(ts_source):
		ts_schema[entry.get_string(2)] = [entry.get_string(1), entry.get_string(3), entry.get_string(4)]
	test.check(not ts_schema.is_empty(), "reads independent TypeScript schema")
	test.deep_equal(Catalog.SCHEMA, ts_schema, "Godot/TypeScript schema")
	var expected_ids: Array = ts_schema.keys()
	expected_ids.sort()
	for table in [values, metadata]:
		var ids: Array = []
		for row in table.rows:
			ids.append(row.id)
		ids.sort()
		test.equal(ids, expected_ids, "table has exact schema id set")
	test.deep_equal(engine.balance, engine.load_balance(values), "active core matches runtime loader")
	for row in values.rows:
		var key: String = Catalog.SCHEMA[row.id][0]
		test.deep_equal(engine.balance.get(key), row.value, "runtime value/" + row.id, 0.0)
	return true


func metadata_rejects_bad_ids() -> bool:
	if not _check_baseline():
		return false
	for side in ["values", "metadata"]:
		for mutation in ["missing", "unknown", "duplicate"]:
			var runtime_copy: Dictionary = values.duplicate(true)
			var authoring_copy: Dictionary = metadata.duplicate(true)
			var rows: Array = runtime_copy.rows if side == "values" else authoring_copy.rows
			match mutation:
				"missing":
					rows.pop_front()
				"unknown":
					rows[0].id = "not-a-parameter"
				"duplicate":
					rows[1].id = rows[0].id
			test.check(not _valid(runtime_copy, authoring_copy), "rejects %s id in %s" % [mutation, side])
	return true


func metadata_rejects_invalid_fields() -> bool:
	if not _check_baseline():
		return false
	for mutation in [
		["source_path", ""], ["source_path", "legacy/web/src/arena/../bad.ts"], ["source_path", "outside.ts"],
		["source_path", "legacy/web/src/arena/__metadata_missing_source__.ts"],
		["source_locator", " "], ["source_revision", "HEAD"], ["decision", "approved"], ["rationale", " "],
	]:
		var copy: Dictionary = metadata.duplicate(true)
		copy.rows[0][mutation[0]] = mutation[1]
		test.check(not _valid(values, copy), "rejects invalid %s (%s)" % mutation)
	return true


func metadata_rejects_malformed_contracts() -> bool:
	if not _check_baseline():
		return false
	for malformed in [null, [], {}]:
		test.check(not _valid(values, malformed), "rejects malformed root %s" % str(malformed))
	var extra_field: Dictionary = metadata.rows[0].duplicate()
	extra_field["value"] = 1
	for mutation in [
		["contract", "other"], ["schema_version", 1], ["columns", []],
		["link_columns", ["source_path"]], ["rows", null], ["rows", [null]], ["rows", [extra_field]],
	]:
		var copy: Dictionary = metadata.duplicate()
		copy[mutation[0]] = mutation[1]
		test.check(not _valid(values, copy), "rejects malformed metadata %s (%s)" % [mutation[0], str(mutation[1])])
	return true


func metadata_joins_by_id() -> bool:
	if not _check_baseline():
		return false
	var copy: Dictionary = metadata.duplicate(true)
	copy.rows.reverse()
	test.check(_valid(values, copy), "metadata row order does not affect the id join")
	return true


func _check_baseline() -> bool:
	var valid: bool = _valid(values, metadata)
	test.check(valid, "metadata fixture follows schema and references existing local sources")
	return valid


func _valid(runtime_table: Variant, authoring_table: Variant) -> bool:
	if engine.load_balance(runtime_table).is_empty() or not authoring_table is Dictionary:
		return false
	if authoring_table.get("contract") != "wf-table/1" or authoring_table.get("schema_version") != 2:
		return false
	if authoring_table.get("columns") != COLUMNS or authoring_table.get("link_columns") != []:
		return false
	if not authoring_table.get("rows") is Array:
		return false
	var revision_pattern := RegEx.create_from_string("^[0-9a-f]{40}$")
	var seen: Dictionary = {}
	for row in authoring_table.rows:
		if not row is Dictionary or row.size() != COLUMNS.size() or not row.has_all(COLUMNS):
			return false
		if not row.id is String or not Catalog.SCHEMA.has(row.id) or seen.has(row.id):
			return false
		if not _valid_source_path(row.source_path) or not _nonempty_text(row.source_locator):
			return false
		if not row.source_revision is String or row.source_revision.length() != 40:
			return false
		if revision_pattern.search(row.source_revision) == null:
			return false
		if row.decision not in DECISIONS or not _nonempty_text(row.rationale):
			return false
		seen[row.id] = true
	return seen.size() == Catalog.SCHEMA.size()


func _valid_source_path(value: Variant) -> bool:
	if not value is String or value.contains(".."):
		return false
	if not value.begins_with("legacy/web/src/arena/") and not value.begins_with("wf/org/design/assets/specs/"):
		return false
	return FileAccess.file_exists("res://" + value)


func _nonempty_text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


func _runtime_sources(directory: String) -> Array[String]:
	var files: Array[String] = []
	for filename in DirAccess.get_files_at(directory):
		if filename.get_extension() in ["gd", "ts", "css", "html"]:
			files.append(directory.path_join(filename))
	for subdir in DirAccess.get_directories_at(directory):
		files.append_array(_runtime_sources(directory.path_join(subdir)))
	return files
