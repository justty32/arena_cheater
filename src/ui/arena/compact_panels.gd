extends RefCounted
## On narrow windows each section remembers its open state independently.
const UI = preload("res://src/ui/shared/widgets.gd")
var compact = false
var sections: Dictionary = {}

func register(parent: Control,id: String,title: String,contents: Array) -> void:
	var toggle = UI.button(parent,id+"Toggle",title,flip.bind(id))
	toggle.clip_text = true
	parent.move_child(toggle,contents[0].get_index())
	sections[id] = {"open":false,"toggle":toggle,"contents":contents,"title":title}
	apply(id)

func set_compact(value: bool) -> void:
	if compact == value:
		return
	compact = value
	for id in sections:
		apply(id)

func flip(id: String) -> void:
	sections[id].open = not sections[id].open
	apply(id)

func show_section(id: String) -> void:
	sections[id].open = true
	apply(id)

func set_summary(id: String,text: String) -> void:
	if sections[id].get("summary","") != text:
		sections[id].summary = text
		apply(id)

func apply(id: String) -> void:
	var section = sections[id]
	section.toggle.visible = compact
	section.toggle.text = ("▾ " if section.open else "▸ ")+section.title
	if not section.open and section.get("summary","") != "":
		section.toggle.text += "　"+section.summary
	for node in section.contents:
		node.visible = not compact or section.open
