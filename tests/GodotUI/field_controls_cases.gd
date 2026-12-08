extends SceneTree
## Standalone headless runner. The main agent schedules this with --script.
const Arena = preload("res://src/sim/arena/engine.gd")
const Field = preload("res://src/ui/arena/field/arena_field.gd")
const Wizards = preload("res://src/ui/arena/field/field_wizards.gd")
var host: SubViewport
var field: Field
var engine = Arena.new()
var state: Dictionary
var chosen: Array = []
var casts: Array = []
var failed = 0
var checks = 0
var frames = 0

func _initialize() -> void:
	run.call_deferred()

func _process(_delta: float) -> bool:
	frames += 1
	if frames > 300:
		printerr("Field controls runner timed out")
		quit(1)
	return false

func check(value: bool,label: String) -> void:
	checks += 1
	if not value:
		failed += 1
		printerr("FAIL ",label)

func move(at: Vector2, buttons: int = 0) -> void:
	var event = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = buttons
	host.push_input(event,true)

func button(at: Vector2,index: MouseButton,down: bool) -> void:
	var event = InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = index
	event.pressed = down
	event.button_mask = (1 << (index-1)) if down else 0
	host.push_input(event,true)

func click(at: Vector2,index: MouseButton) -> void:
	button(at,index,true)
	button(at,index,false)

func touch(at: Vector2,down: bool) -> void:
	var event = InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	host.push_input(event,true)

func run() -> void:
	host = SubViewport.new()
	host.size = Vector2i(640,420)
	root.add_child(host)
	field = Field.new()
	host.add_child(field)
	field.size = Vector2(host.size)
	field.targeted.connect(func(target): chosen.append(target.duplicate()))
	field.cast_requested.connect(func(target): casts.append(target.duplicate()))
	state = engine.create_arena(42)
	state.status = "paused"
	field.present(engine,state,"",{})
	await process_frame
	host.notify_mouse_entered()
	var fighter: Dictionary = state.fighters[0]
	var at = field.body_rect(fighter).get_center()
	move(at)
	click(at,MOUSE_BUTTON_LEFT)
	check(chosen == [{"fighterId":fighter.id}],"field hit-test selects fighter")
	button(at,MOUSE_BUTTON_LEFT,true)
	move(at+Vector2(34,10),MOUSE_BUTTON_MASK_LEFT)
	check(field.pan_offset.distance_to(Vector2(34,10)) < 0.001,"pan follows displacement")
	move(at,MOUSE_BUTTON_MASK_LEFT)
	button(at,MOUSE_BUTTON_LEFT,false)
	check(chosen.size() == 1,"drag returning to origin cannot select")
	var world = field.world_point(at)
	click(at,MOUSE_BUTTON_WHEEL_UP)
	check(field.zoom > 1 and field.project(world).distance_to(at)<1,"wheel zoom preserves cursor anchor")
	field.reset_camera()
	click(Vector2(3,3),MOUSE_BUTTON_LEFT)
	check(chosen.back() == {},"empty selection clears inspector")
	test_targets()
	test_areas()
	test_wizard_seats()
	print("Field controls: %d checks, %d failures"%[checks,failed])
	quit(1 if failed else 0)

func test_wizard_seats() -> void:
	var match_state = engine.create_arena(42)
	var configured = engine.configure_match(match_state, {"supportedId":match_state.fighters[0].id,"opponentCount":6,"difficulty":"normal"})
	check(configured and match_state.get("opponents", []).size() == 6, "six wizards configured")
	if not configured:
		return
	var original = match_state.duplicate(true)
	field.present(engine, match_state, "", {})
	for dimensions in [Vector2(240,160), Vector2(336,332), Vector2(360,230), Vector2(640,420), Vector2(960,540)]:
		field.size = dimensions
		field.reset_camera()
		var labels = field._wizards.labels(field, match_state)
		check(labels.size() == 7, "all seven named wizards")
		var previous: Array = []
		var reserved = field._wizards.reserved_rects(labels)
		for label in labels:
			var detail = "%s at %s, bounds %s" % [label.text, dimensions, label.bounds]
			check(label.visible and Rect2(Vector2.ZERO, dimensions).encloses(label.bounds), "complete label in frame: " + detail)
			check(not previous.any(func(r): return r.intersects(label.bounds)), "separate wizard labels: " + detail)
			previous.append(label.bounds)
			check(reserved.has(label.body) and reserved.has(label.bounds), "name and silhouette reserved: " + detail)
		for i in range(7):
			var seat = Wizards.seat(field.radius, i)
			var foot = field.project(seat)
			var hat = foot + Vector2.UP * 40 * Wizards.figure_scale(field)
			check(foot.distance_to(hat) >= 23.99, "wizard silhouette at default zoom is at least 24px")
			check(seat.length() > field.radius and Rect2(Vector2.ZERO, dimensions).has_point(hat)
				and Rect2(Vector2.ZERO, dimensions).has_point(foot), "default frame contains exterior wizard %d" % i)
			field.select_at(foot)
			check(chosen.back() == {}, "wizard has no fighter hitbox")
	field.pan_by(Vector2(-30,20))
	field.zoom_at(field.center,2)
	var world = Wizards.seat(field.radius, 4)
	check(field.world_point(field.project(world)).is_equal_approx(world), "wizard uses field camera transform")
	field.notice_cast("stone", {})
	check(field._wizards.player_light > 0 and match_state == original, "player staff flashes without mutating simulation")
	var npc: Dictionary = match_state.opponents[0]
	match_state.status = "paused"
	npc.lastAction = {"kind":"cast", "time":match_state.time}
	field.present(engine, match_state, "", {})
	check(field._wizards.npc_lights.get(npc.id) == 1.0, "NPC staff flashes on cast")
	field._wizards.npc_pulses[npc.id].custom_step(1.0)
	field.present(engine, match_state, "", {})
	check(field._wizards.npc_lights.get(npc.id) == 0.0, "paused simulation permits visual fade without replay")
	field.present(engine, engine.create_arena(1), "", {})
	check(field._wizards.player_light == 0 and field._wizards.seen_casts.is_empty(), "new match clears staff flashes")
	field.size = Vector2.ONE
	check(field._wizards.labels(field, field._state).all(func(p): return not p.visible), "one-pixel layout limit hides labels too large to fit")

func prepare(id: String) -> void:
	state.hand[0].cardId = id
	state.stones = []
	for i in 5:
		state.stones.append({"id":1000+i,"color":"green" if id == "growth" else ("blue" if id=="deliberate" else "red")})
	var card: Dictionary = engine.cards[id]
	var payment = engine.find_payment(state,card.cost)
	field.configure_cast(state.hand[0].id,payment if payment != null else [])
	field.present(engine,state,"",card)

func test_targets() -> void:
	var front = state.fighters[0]
	var back = state.fighters[1]
	front.x = 0
	front.y = 0.1
	back.x = 0
	back.y = 0
	back.hp -= 2
	prepare("growth")
	var at: Vector2 = field.body_rect(front).get_center()
	move(at)
	check(field.preview.target == {"fighterId":front.id} and field.preview.reason == "target-full-health","front invalid candidate wins before validation")
	click(at,MOUSE_BUTTON_RIGHT)
	check(casts.is_empty(),"invalid candidate never casts on neighbour")
	front.hp -= 2
	field.present(engine,state,"",engine.cards.growth)
	check(field.preview.ok,"valid healing preview")
	front.hp = 0
	click(at,MOUSE_BUTTON_RIGHT)
	check(casts.is_empty() and field.preview.reason == "target-dead","death before confirm cannot retarget")
	prepare("spear")
	var drop = field.project(Vector2(2,2))
	touch(drop,true)
	touch(drop,false)
	move(Vector2(80,160))
	field.confirm_saved_target()
	check(casts.size()==1 and field.point_of(casts.back()).distance_to(Vector2(2,2))<0.001,"touch confirms saved world point independently of mouse")
	prepare("deliberate")
	field.confirm_saved_target()
	check(casts.size()==1,"switching cards forgets touch target")
	move(at)
	click(at,MOUSE_BUTTON_RIGHT)
	check(casts.size()==2 and casts.back()=={},"self confirms exactly once with empty target")
	field.configure_cast(state.hand[0].id,[])
	click(at,MOUSE_BUTTON_RIGHT)
	check(casts.size()==2 and field.preview.reason=="invalid-payment","current payment revalidated")
	field.interaction_blocked = true
	click(at,MOUSE_BUTTON_RIGHT)
	check(casts.size()==2,"modal blocks confirmation")

func test_areas() -> void:
	field.interaction_blocked = false
	prepare("lightning-rain")
	var far = Vector2(1,1)
	move(far)
	check(field.preview.reason == "outside-arena","area rejects outside arena")
	var empty = field.project(Vector2(2,2))
	move(empty)
	check(field.preview.reason == "empty-area","empty circle is invalid inside floor")
	var before = state.duplicate(true)
	click(empty,MOUSE_BUTTON_RIGHT)
	check(state == before and casts.size()==2,"invalid area neither emits nor mutates simulation")
	var victim = state.fighters[2]
	var foot = field.project(field.point_of(victim))
	move(foot+Vector2(4,0))
	check(field.preview.target == {"x":victim.x,"y":victim.y} and victim.id in field.preview.affected,"area snaps to actual world coordinates")
	check(field.preview.ok and field.preview.classification=="傷害","red area is valid with exact payment")
	state.status = "ready"
	field.present(engine,state,"",engine.cards["lightning-rain"])
	check(field.preview.reason=="not-started","geometrically valid area respects phase")
	state.status = "paused"
	prepare("stone")
	move(field.project(Vector2(0,-3)))
	check(field.preview.reason=="out-of-range","limited throw respects seat distance")
	prepare("bear-trap")
	move(empty)
	check(field.preview.classification=="控制／其他","bear trap uses control category")
