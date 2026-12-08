extends RefCounted

const Paint = preload("field_paint.gd")
const Gear = preload("field_equipment.gd")
const SKIN = {
	"wolf": Color("#a9b5ba"), "bear": Color("#a17a56"), "bull": Color("#99705a"),
	"elephant": Color("#9babb1"), "porcupine": Color("#b18d71"),
	"snake": Color("#81986c"), "deer": Color("#c19a6d"),
}


static func _bone(canvas: CanvasItem, start: Vector2, end: Vector2, width: float, tint: Color) -> void:
	canvas.draw_line(start, end, Gear.EDGE, width + 2.0, true)
	canvas.draw_line(start, end, tint, width, true)
	canvas.draw_circle(start, width * 0.5, tint, true, -1, true)
	canvas.draw_circle(end, width * 0.5, tint, true, -1, true)


static func _leg(canvas: CanvasItem, x: float, step: float, skin: Color) -> void:
	var hip: Vector2 = Vector2(x,-17)
	var knee: Vector2 = hip + Vector2(0,10).rotated(step)
	var ankle: Vector2 = knee + Vector2(0,9).rotated(step * 0.35)
	_bone(canvas, hip, knee, 8, Color("#514b57"))
	_bone(canvas, knee, ankle, 6, skin)
	Paint.ellipse(canvas,ankle + Vector2(2,1),Vector2(6,3),Color("#48403b"),Gear.EDGE,1,16)


## Solve the elbow for two connected 13-unit bones, keeping the hand on the grip.
static func _arm(canvas: CanvasItem, torso: Transform2D, x: float, grip: Vector2,
		skin: Color, equipment: String, angle: float, pull: float = 0.0) -> void:
	canvas.draw_set_transform_matrix(torso)
	var shoulder: Vector2 = Vector2(x,-19)
	var delta: Vector2 = grip - shoulder
	var bend: float = sqrt(maxf(0.0, 169.0 - delta.length_squared() * 0.25))
	var elbow: Vector2 = shoulder.lerp(grip, 0.5) + Vector2(-delta.y, delta.x).normalized() * bend
	_bone(canvas, shoulder, elbow, 7, skin)
	_bone(canvas, elbow, grip, 6, skin)
	canvas.draw_set_transform_matrix(torso * Transform2D(angle, grip))
	Gear.draw(canvas, equipment, pull)
	canvas.draw_set_transform_matrix(torso)


static func _head(canvas: CanvasItem, species: String, skin: Color) -> void:
	for side: float in [-1.0,1.0]:
		match species:
			"wolf":
				Gear.shape(canvas,[side*10,-8,side*10,-22,side,-13],skin)
			"bear", "elephant":
				var radii: Vector2 = Vector2(8,12) if species == "elephant" else Vector2(5,5)
				Paint.ellipse(canvas,Vector2(side*10,-11),radii,skin,Gear.EDGE,1,20)
			"bull", "deer":
				var joint: Vector2 = Vector2(side*12,-19)
				_bone(canvas,Vector2(side*6,-10),joint,3,Color("#dbc89f"))
				_bone(canvas,joint,Vector2(side*11,-26),2,Color("#dbc89f"))
				if species == "deer":
					_bone(canvas,joint,Vector2(side*18,-24),2,Color("#dbc89f"))
	if species == "porcupine":
		for i in range(7):
			var direction: Vector2 = Vector2.from_angle(PI + i * PI / 6.0)
			var normal: Vector2 = direction.orthogonal() * 3.0
			var base: Vector2 = Vector2(0,-6) + direction * 7.0
			canvas.draw_colored_polygon(PackedVector2Array([base-normal,base+direction*13.0,
				base+normal]),Color("#e4d9af"))
	var head_size: Vector2 = Vector2(11,9) if species == "snake" else Vector2(10,12)
	Paint.ellipse(canvas,Vector2(0,-6),head_size,skin,Gear.EDGE,1.5,24)
	if species == "elephant":
		_bone(canvas,Vector2(3,0),Vector2(8,11),7,skin)
		_bone(canvas,Vector2(8,11),Vector2(4,16),6,skin)
		for side: float in [-1.0,1.0]:
			_bone(canvas,Vector2(side*7,1),Vector2(side*9,8),2,Color("#eee6cc"))
	else:
		Paint.ellipse(canvas,Vector2(3,0),Vector2(8,5),Color("#d1bda0"),Gear.EDGE,1,16)
		canvas.draw_circle(Vector2(7,-1),2,Gear.EDGE)
	for x: float in [-4.0,6.0]:
		canvas.draw_circle(Vector2(x,-9),2,Color("#f9e8ad"))
		canvas.draw_circle(Vector2(x+0.5,-9),1,Gear.EDGE)


static func fighter(field, data: Dictionary) -> void:
	var pose: String = data.pose
	var species: String = data.species
	var weapon: String = data.weapon
	var skin: Color = SKIN.get(species, Color("#b7aaa0"))
	var facing: float = data.facing
	var fall: float = 0.0
	if pose in ["dead","fallen"]:
		fall = 1.0
	elif pose == "rising":
		fall = 1.0 - field.rise_progress(data)
	var lean: float = fall * PI / 2.0
	if pose == "airborne":
		lean = -0.55 * cos(facing)
	var actor: float = field.actor_scale(data)
	var root: Transform2D = Transform2D(lean,field.visual_position(data))
	root = root.scaled_local(Vector2.ONE * actor).translated_local(Vector2(-15 * fall,0))
	root = root.scaled_local(Vector2(-1 if cos(facing) < 0 else 1, 1))
	var time: float = field.sim_time
	var step: float = sin(time * 2.0) * 0.025
	if pose == "walk":
		step = sin(time * 12.0 + str(data.id).to_int()) * 0.58
		root = root.translated_local(Vector2(0,absf(step)*3))
	field.draw_set_transform_matrix(root)
	_leg(field,-6,step,skin)
	_leg(field,6,-step,skin)
	var recoil: float = -0.2 if pose == "hit" else (0.14 if pose == "parry" else 0.0)
	var torso: Transform2D = root * Transform2D(recoil,Vector2(0,-14))
	var elapsed: float = time - float(data.get("lastAttack",time))
	var duration: float = float(data.get("poseUntil",time)) - float(data.get("lastAttack",time))
	var progress: float = clampf(elapsed / maxf(0.001,duration),0,1) if pose == "attack" else 0.0
	var strike: float = sin(progress*PI)*1.25
	var grip: Vector2 = Vector2(14+strike*9-step*5,2-strike*12)
	var grip_angle: float = -strike*0.8
	var pull: float = 0.0
	var defending: bool = pose in ["block","parry"]
	var left: Vector2 = Vector2(10,-13) if defending else Vector2(-16+step*6,1)
	var shield: String = "shield" if data.get("shield",false) else "fists"
	match weapon:
		"spear":
			var direction: Vector2 = Vector2(absf(cos(facing)),sin(facing)*Paint.FORESHORTENING)
			grip = Vector2(17,-8) + direction * 17 * progress * progress
			grip_angle = direction.angle() + PI/2 - 0.18*(1-progress)
		"hatchet":
			grip = Vector2(17+8*progress,-4-6*sin(progress*PI))
			grip_angle = 0.18 - 0.6*sin(progress*PI) + 1.3*progress*progress
		"club":
			grip_angle = -0.25-strike*0.8
			grip = Vector2(13-strike*3,-6-strike*9)
			left = grip + Vector2(0,7).rotated(grip_angle)
			shield = "fists"
		"bow":
			grip = Vector2(21,-17)
			pull = 7+strike*4 if pose == "attack" else 3
			left = grip - Vector2(pull,0)
			shield = "fists"
	var two_hands: bool = weapon in ["club","bow"]
	var away: bool = sin(facing) < 0 and not two_hands
	if away:
		_arm(field,torso,-12,left,skin,shield,0)
	if not two_hands:
		_arm(field,torso,12,grip,skin,weapon,grip_angle,pull)
	field.draw_set_transform_matrix(torso)
	var cloth: Color = Paint.color(data.color,Color("#b58062"))
	Gear.shape(field,[-11,-24,10,-24,13,-7,8,1,-8,1,-13,-7],cloth.darkened(0.45) if pose == "dead" else cloth)
	field.draw_rect(Rect2(-10,-5,21,6),Color("#443e48"))
	field.draw_rect(Rect2(-2,-5,5,5),Color("#c7a869"))
	field.draw_set_transform_matrix(torso * Transform2D(step*0.04,Vector2(0,-26)))
	_head(field,species,skin)
	if two_hands:
		_arm(field,torso,12,grip,skin,weapon,grip_angle,pull)
	if not away:
		_arm(field,torso,-12,left,skin,shield,-0.5 if pose == "parry" else 0.0)
	field.draw_set_transform_matrix(Transform2D.IDENTITY)
