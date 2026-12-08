extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")

static func distance(a: Dictionary, b: Dictionary) -> float:
	return hypot2(a.x - b.x, a.y - b.y)

# Scale first, as in JavaScript Math.hypot. The order matters for near-tied targets.

static func hypot2(dx: float, dy: float) -> float:
	var largest = maxf(absf(dx), absf(dy))
	if largest == 0.0 or is_inf(largest):
		return largest
	var smaller = minf(absf(dx), absf(dy)) / largest
	return sqrt(1.0 + smaller * smaller) * largest

static func within(point: Dictionary, radius: float) -> bool:
	return point.has_all(["x", "y"]) and is_finite(point.x) and is_finite(point.y) and distance(point, {"x": 0, "y": 0}) <= radius

static func is_throwable_target(ctx: Config, card: Dictionary, point: Dictionary) -> bool:
	return card.target == "ground" and within(point, ctx.throw_target_radius) and (not card.has("throwRange") or distance(point, ctx.throw_origin) <= card.throwRange)

static func is_trap_target(ctx: Config, card: Dictionary, point: Dictionary) -> bool:
	return card.target == "trap" and within(point, ctx.throw_target_radius)

static func is_area_spell_target(ctx: Config, card: Dictionary, point: Dictionary) -> bool:
	return card.target == "area" and within(point, ctx.arena_radius)

static func area_spell_targets(ctx: Config, fighters: Array, card: Dictionary, point: Dictionary) -> Array:
	if not is_area_spell_target(ctx, card, point):
		return []
	return fighters.filter(func(f): return f.hp > 0 and distance(f, point) <= card.areaRadius)

static func swept_circle_time(a0: Dictionary, a1: Dictionary, b0: Dictionary, b1: Dictionary, radius: float):
	var x: float = a0.x - b0.x
	var y: float = a0.y - b0.y
	var vx: float = a1.x - a0.x - (b1.x - b0.x)
	var vy: float = a1.y - a0.y - (b1.y - b0.y)
	var c = x * x + y * y - radius * radius
	if c <= 0:
		return 0.0
	var a = vx * vx + vy * vy
	if a < 1e-12:
		return null
	var b = 2 * (x * vx + y * vy)
	var discriminant = b * b - 4 * a * c
	if discriminant < 0:
		return null
	var t = (-b - sqrt(discriminant)) / (2 * a)
	return clampf(t, 0, 1) if t >= -1e-9 and t <= 1 + 1e-9 else null

static func clamp_fighter(ctx: Config, fighter: Dictionary) -> void:
	var radius = hypot2(fighter.x, fighter.y)
	var limit = ctx.arena_radius - fighter.radius
	if radius > limit:
		fighter.x *= limit / radius
		fighter.y *= limit / radius
