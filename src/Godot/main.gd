extends MarginContainer

const UI = preload("res://src/Godot/widgets.gd")
const Arena = preload("res://src/Godot/arena_view.gd")
const Classic = preload("res://src/Godot/Classic/classic_view.gd")
var mode = ""
var view
var content: Control
var body: VBoxContainer
var switch_button: Button

func _ready() -> void:
	theme = UI.theme()
	body = UI.add(self, VBoxContainer.new(), "Workspace")
	var header = UI.add(body, HBoxContainer.new(), "Header")
	var title = UI.label(header, "Title", "♜  詐賭競技場")
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#e7ca8a"))
	switch_button = UI.button(header, "ModeSwitch", "", _switch)
	show_mode("classic" if "--classic" in OS.get_cmdline_user_args() else "arena")

func _switch() -> void:
	show_mode("arena" if mode == "classic" else "classic")

func show_mode(next: String) -> void:
	if next == mode or next not in ["arena","classic"]:
		return
	mode = next
	if mode == "classic":
		_mount_classic("duel",73021,1.0)
	else:
		_remove_content()
		view = Arena.new()
		content = view
		view.name = "Arena"
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(content)
		view.toggle.grab_focus()
	switch_button.text = "返回八門鬥場" if mode == "classic" else "經典棋盤"

func _remove_content() -> void:
	if is_instance_valid(content):
		body.remove_child(content)
		content.queue_free()

func _mount_classic(battle_mode: String, seed_value: int, speed: float) -> void:
	_remove_content()
	var scroll = ScrollContainer.new()
	scroll.name = "ClassicScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content = scroll
	view = Classic.new()
	view.name = "Classic"
	view.configure(battle_mode,seed_value,speed)
	view.mode_requested.connect(_mount_classic)
	scroll.add_child(view)
	body.add_child(scroll)
	switch_button.grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(view):
		if view.has_method("pause_on_focus_loss"):
			view.pause_on_focus_loss()
