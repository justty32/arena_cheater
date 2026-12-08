extends SceneTree

const FONT_PATH = "res://assets/fonts/arena-sans-tc.ttf"
const BALANCE_PATH = "res://src/arena/data/arena-balance.json"
var characters: Dictionary = {}
var failures = 0
var scripts = 0

func _initialize() -> void:
	var font = ResourceLoader.load(FONT_PATH) as FontFile
	if font == null:
		printerr("Cannot load FontFile: ", FONT_PATH)
		quit(1)
		return
	font.allow_system_fallback = false
	font.fallbacks = []
	scan_scripts("res://src")
	var json = JSON.new()
	if json.parse(read_text(BALANCE_PATH)) == OK and json.data is Dictionary:
		collect_json(json.data)
	else:
		fail("Invalid balance JSON: " + json.get_error_message())
	if scripts == 0 or characters.is_empty():
		fail("No GDScript or Chinese characters found")
	for code: int in characters:
		if not font.has_char(code):
			fail("Missing U+%04X %s in %s" % [code, String.chr(code), characters[code]])
	print("GodotUI font: %d scripts, %d distinct Chinese characters, %d failures" % [scripts, characters.size(), failures])
	quit(1 if failures else 0)

func scan_scripts(path: String) -> void:
	var directory = DirAccess.open(path)
	if directory == null:
		fail("Cannot open directory: " + path)
		return
	for file in directory.get_files():
		if file.ends_with(".gd"):
			var source = path.path_join(file)
			collect_text(read_text(source), source)
			scripts += 1
	for subdirectory in directory.get_directories():
		scan_scripts(path.path_join(subdirectory))

func read_text(path: String) -> String:
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		fail("Cannot read: " + path)
		return ""
	return file.get_as_text()

func collect_json(value: Variant) -> void:
	if value is Dictionary:
		for key: String in value:
			collect_text(key, BALANCE_PATH)
			collect_json(value[key])
	elif value is Array:
		for item in value:
			collect_json(item)
	elif value is String:
		collect_text(value, BALANCE_PATH)

func collect_text(value: String, path: String) -> void:
	for i in value.length():
		var code = value.unicode_at(i)
		if code >= 0x3400 and code <= 0x9fff and not characters.has(code):
			characters[code] = path

func fail(message: String) -> void:
	failures += 1
	printerr(message)
