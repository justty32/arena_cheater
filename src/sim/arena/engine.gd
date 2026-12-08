extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const SimBase = preload("res://src/sim/common/sim_base.gd")
const Stones = preload("res://src/sim/arena/rules/stones.gd")
const Policy = preload("res://src/sim/arena/opponents/policy.gd")
const Throws = preload("res://src/sim/arena/rules/throws.gd")
const Combat = preload("res://src/sim/arena/rules/combat.gd")
const Damage = preload("res://src/sim/arena/rules/damage.gd")
const Outcome = preload("res://src/sim/arena/rules/outcome.gd")
const Traps = preload("res://src/sim/arena/rules/traps.gd")
const Status = preload("res://src/sim/arena/rules/status.gd")
const Turn = preload("res://src/sim/arena/opponents/turn.gd")
const Geometry = preload("res://src/sim/arena/rules/geometry.gd")
const CardPlay = preload("res://src/sim/arena/rules/card_play.gd")
const Roster = preload("res://src/sim/arena/opponents/roster.gd")
const Setup = preload("res://src/sim/arena/setup.gd")
const Deck = preload("res://src/sim/arena/rules/deck.gd")
const Equipment = preload("res://src/sim/arena/rules/equipment.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")

const COLORS = Stones.COLORS
const STEP = SimBase.STEP

var ctx: Config
var balance: Dictionary:
	get:
		return ctx.balance
var cards: Dictionary:
	get:
		return ctx.cards
var throw_origin: Dictionary:
	get:
		return ctx.throw_origin
var throw_profiles: Dictionary:
	get:
		return ctx.throw_profiles
var arena_radius: float:
	get:
		return ctx.arena_radius
var spike_pit_radius: float:
	get:
		return ctx.spike_pit_radius
var throw_target_radius: float:
	get:
		return ctx.throw_target_radius

func _init(source: String = Config.DEFAULT_PATH) -> void:
	ctx = Config.new(source)

func toggle_arena(state: Dictionary) -> void:
	if state.status != "finished" and state.get("pendingDeliberation") == null:
		state.status = "paused" if state.status == "running" else "running"

func set_speed(state: Dictionary, speed: Variant) -> void:
	state.speed = speed

func set_supported(state: Dictionary, fighter_id: String) -> void:
	state.supportedId = fighter_id

func advance_arena(state: Dictionary, elapsed_seconds: float) -> void:
	if state.status != "running" or not is_finite(elapsed_seconds) or elapsed_seconds <= 0 or not is_finite(state.speed) or state.speed <= 0:
		return
	state.accumulator += elapsed_seconds * state.speed
	while state.accumulator + 1e-9 >= STEP and state.status == "running":
		state.accumulator = maxf(0, state.accumulator - STEP)
		_step(state)
	if state.status == "finished":
		state.accumulator = 0.0

func _step(state: Dictionary) -> void:
	var started_at: float = state.time
	state.time += STEP
	Throws.advance_items(ctx, state, STEP)
	Combat.advance_arrows(ctx, state, STEP)
	Damage.advance_dung_damage(ctx, state)
	var may_act = not Outcome.is_resolving_arena(ctx, state)
	var positions = Traps.trap_movement_start(state, started_at) if may_act and not state.traps.is_empty() else null
	for fighter in state.fighters:
		if may_act:
			Combat.act(ctx, state, fighter, STEP)
		else:
			Status.sync_stamina(ctx, fighter, state.time)
			Status.advance_control(ctx, state, fighter)
			if fighter.pose == "attack":
				fighter.pose = "idle"
	Combat.separate_fighters(ctx, state)
	if may_act and not state.traps.is_empty():
		Traps.advance_traps(ctx, state, started_at, positions)
	if not state.get("opponents", []).is_empty():
		Turn.advance_opponents(ctx, state)
	state.effects = state.effects.filter(func(e): return state.time - e.at < 1.8)
	var alive: Array = state.fighters.filter(func(f): return f.hp > 0)
	if (not may_act or alive.size() <= 1) and not state.traps.is_empty():
		state.traps = []
	if alive.size() > 1 and state.time < ctx.balance.matchDuration:
		return
	if state.arrows.is_empty() and state.items.all(func(item): return item.landed) and not Status.has_pending_dung_damage(state):
		Outcome.finish(state, alive)

func area_spell_targets(fighters: Array, card: Dictionary, point: Dictionary) -> Array:
	return Geometry.area_spell_targets(ctx, fighters, card, point)

func can_use_cards(state: Dictionary) -> bool:
	return CardPlay.can_use_cards(ctx, state)

func choose_deliberation(state: Dictionary, offer: Variant, index: Variant) -> bool:
	return CardPlay.choose_deliberation(state, offer, index)

func configure_match(state: Dictionary, options: Dictionary) -> bool:
	return Roster.configure_match(ctx, state, options)

func create_arena(seed_value: Variant = 73021) -> Dictionary:
	return Setup.create_arena(ctx, seed_value)

func find_payment(state: Dictionary, cost: Dictionary) -> Variant:
	return Stones.find_payment(state, cost)

func is_resolving_arena(state: Dictionary) -> bool:
	return Outcome.is_resolving_arena(ctx, state)

func known_upcoming_cards(state: Dictionary) -> Array:
	return Deck.known_upcoming_cards(state)

func payment_status(state: Dictionary, cost: Dictionary, stone_ids: Array) -> Dictionary:
	return Stones.payment_status(state, cost, stone_ids)

func play_card(state: Dictionary, hand_card_id: Variant, target: Dictionary, stone_ids: Array) -> bool:
	return CardPlay.play_card(ctx, state, hand_card_id, target, stone_ids)

func preview_throw_contact(card: Dictionary, aim, fighters: Array):
	return Throws.preview_throw_contact(ctx, card, aim, fighters)

func redraw_stones(state: Dictionary, hand_card_id: Variant, stone_ids: Array) -> bool:
	return CardPlay.redraw_stones(ctx, state, hand_card_id, stone_ids)

func validate_card_play(state: Dictionary, hand_card_id: Variant, target: Dictionary, stone_ids: Array) -> Dictionary:
	return CardPlay.validate_card_play(ctx, state, hand_card_id, target, stone_ids)

func _card_fighter(state: Dictionary, target: Dictionary) -> Variant:
	return CardPlay.card_fighter(state, target)

func act(state: Dictionary, fighter: Dictionary, dt: float) -> void:
	Combat.act(ctx, state, fighter, dt)

func advance_arrows(state: Dictionary, dt: float) -> void:
	Combat.advance_arrows(ctx, state, dt)

func advance_control(state: Dictionary, fighter: Dictionary) -> bool:
	return Status.advance_control(ctx, state, fighter)

func advance_items(state: Dictionary, _dt: float = 0.0) -> void:
	Throws.advance_items(ctx, state, _dt)

func advance_opponents(state: Dictionary) -> void:
	Turn.advance_opponents(ctx, state)

func advance_traps(state: Dictionary, started_at: float, positions: Variant) -> void:
	Traps.advance_traps(ctx, state, started_at, positions)

func apply_dung_status(state: Dictionary, target: Dictionary) -> void:
	Status.apply_dung_status(ctx, state, target)

func apply_health_damage(state: Dictionary, target: Dictionary, damage: float, source_fighter_id = null) -> void:
	Damage.apply_health_damage(ctx, state, target, damage, source_fighter_id)

func attack_damage(fighter: Dictionary) -> float:
	return Damage.attack_damage(ctx, fighter)

func can_equip(fighter: Dictionary, weapon: String) -> bool:
	return Equipment.can_equip(fighter, weapon)

func can_pay_cost(state: Dictionary, cost: Dictionary, stone_ids: Array) -> bool:
	return Stones.can_pay_cost(state, cost, stone_ids)

func damage_fighter(state: Dictionary, target: Dictionary, raw_damage: float, origin: Dictionary, attacker = null, knockback: bool = false, source_fighter_id = null) -> bool:
	return Damage.damage_fighter(ctx, state, target, raw_damage, origin, attacker, knockback, source_fighter_id)

func distance(a: Dictionary, b: Dictionary) -> float:
	return Geometry.distance(a, b)

func draw_card(state: Dictionary) -> void:
	Deck.draw_card(state)

func draw_stones(state: Dictionary, count: int) -> void:
	Stones.draw_stones(state, count)

func equip(fighter: Dictionary, weapon: String) -> void:
	Equipment.equip(ctx, fighter, weapon)

func fire_arrow(state: Dictionary, fighter: Dictionary) -> void:
	Combat.fire_arrow(ctx, state, fighter)

func format_hp(value: float) -> String:
	return Feedback.format_hp(value)

func has_buff(fighter: Dictionary, kind: String) -> bool:
	return Status.has_buff(fighter, kind)

func hit(state: Dictionary, fighter: Dictionary) -> void:
	Combat.hit(ctx, state, fighter)

func hypot2(dx: float, dy: float) -> float:
	return Geometry.hypot2(dx, dy)

func is_area_spell_target(card: Dictionary, point: Dictionary) -> bool:
	return Geometry.is_area_spell_target(ctx, card, point)

func is_throwable_target(card: Dictionary, point: Dictionary) -> bool:
	return Geometry.is_throwable_target(ctx, card, point)

func keep_deliberation_paused(state: Dictionary) -> void:
	CardPlay.keep_deliberation_paused(state)

func load_balance(table) -> Dictionary:
	return Config.load_balance(table)

func match_options(state: Dictionary) -> Dictionary:
	return Roster.match_options(state)

func place_trap(state: Dictionary, point: Dictionary, kind: String) -> void:
	Traps.place_trap(ctx, state, point, kind)

func separate_fighters(state: Dictionary) -> void:
	Combat.separate_fighters(ctx, state)

func swept_circle_time(a0: Dictionary, a1: Dictionary, b0: Dictionary, b1: Dictionary, radius: float):
	return Geometry.swept_circle_time(a0, a1, b0, b1, radius)

func sync_stamina(fighter: Dictionary, time: float) -> void:
	Status.sync_stamina(ctx, fighter, time)

func trap_movement_start(state: Dictionary, started_at: float) -> Variant:
	return Traps.trap_movement_start(state, started_at)
