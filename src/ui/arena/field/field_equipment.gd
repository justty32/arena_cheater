extends RefCounted

const Paint = preload("field_paint.gd")
const STEEL = Color("#d1dfdf")
const WOOD = Color("#b28a57")
const EDGE = Color("#302b31")


static func shape(canvas: CanvasItem, coords: PackedFloat32Array, tint: Color) -> void:
	var points: PackedVector2Array = []
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	canvas.draw_colored_polygon(points, tint)
	points.append(points[0])
	canvas.draw_polyline(points, EDGE, 1.2, true)


## Coordinates are relative to the hand or to a projectile's rotation centre.
static func draw(canvas: CanvasItem, kind: String, pull: float = 0.0) -> void:
	match kind:
		"sword":
			shape(canvas, [-2,1,-2,-21,1,-28,4,-21,3,1], STEEL)
			canvas.draw_rect(Rect2(-1, 0, 4, 10), WOOD)
			canvas.draw_rect(Rect2(-7, 0, 15, 3), Color("#c9a667"))
		"spear":
			canvas.draw_rect(Rect2(-1.7, -26, 3.4, 44), WOOD)
			shape(canvas, [0,-43,5,-30,2,-24,-2,-24,-5,-30], STEEL)
			canvas.draw_line(Vector2(0,-39),Vector2(0,-26),Color("#8ba5aa"),1.2)
		"club":
			shape(canvas, [-2,8,-3,-8,-7,-17,-5,-25,4,-26,7,-19,3,-8,2,8], WOOD)
			canvas.draw_line(Vector2(-3,-21),Vector2(0,-8),Color("#d3b78a"),1.5)
		"hatchet":
			shape(canvas, [-2,10,-2,-21,2,-21,2,8], WOOD)
			shape(canvas, [-5,-22,5,-21,14,-25,18,-18,15,-8,6,-14,-5,-16], STEEL)
		"shield":
			Paint.ellipse(canvas,Vector2(0,-4),Vector2(12,14),WOOD,EDGE)
			Paint.ellipse(canvas,Vector2(0,-4),Vector2(9,11),Color("#52626b"),STEEL)
			canvas.draw_line(Vector2(-8,-4),Vector2(8,-4),WOOD,2)
			canvas.draw_line(Vector2(0,-14),Vector2(0,7),WOOD,2)
			canvas.draw_circle(Vector2(0,-4),3,Color("#d5bc85"))
		"bow":
			canvas.draw_polyline(Paint.ellipse_points(Vector2(-2,0),Vector2(11,22),
				16,-PI/2,PI/2), WOOD, 3, true)
			canvas.draw_polyline(PackedVector2Array([Vector2(-2,-22),Vector2(-pull,0),
				Vector2(-2,22)]), Color("#ede0c6"), 1.1, true)
			if pull > 1:
				canvas.draw_line(Vector2(-pull,0),Vector2(24,0),WOOD,1.5)
				shape(canvas,[27,0,21,-3,21,3],STEEL)
		"stone":
			shape(canvas,[-12,5,-10,-6,0,-12,11,-5,13,5,4,11,-7,10],Color("#929ca8"))
			shape(canvas,[-10,-6,0,-12,6,-3,-4,1],Color("#c3ccd1"))
		"pot":
			for side: float in [-1.0,1.0]:
				Paint.ellipse(canvas,Vector2(side*11,-3),Vector2(6,8),Color.TRANSPARENT,WOOD,3)
			shape(canvas,[-6,-16,6,-16,6,-9,13,0,12,10,5,16,-5,16,-12,10,-13,0,-6,-9],
				Color("#bc7c50"))
			canvas.draw_rect(Rect2(-8,-18,16,4),Color("#eabb81"))
			canvas.draw_line(Vector2(-11,0),Vector2(11,0),Color("#edd09d"),2)
		"dung":
			for lump: Vector2 in [Vector2(-9,2), Vector2(1,-4), Vector2(9,3)]:
				Paint.ellipse(canvas,lump,Vector2(9,8),Color("#927253"),EDGE,1.2,16)
			shape(canvas,[0,-8,6,-1,0,6,-6,-1], Color("#ac89a2"))
