extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Policy = preload("res://src/sim/arena/opponents/policy.gd")
const Outcome = preload("res://src/sim/arena/rules/outcome.gd")
const CardPlay = preload("res://src/sim/arena/rules/card_play.gd")
const Roster = preload("res://src/sim/arena/opponents/roster.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")

const RESOURCES = ["hand", "stones", "deck", "discard", "randomState", "knownUpcomingCount",
	"redrawAvailableAt", "latestThrow", "nextId"]

const WORLD = ["fighters", "items", "traps", "arrows", "effects", "logs", "time", "status", "nextId"]

static func advance_opponents(ctx: Config, state: Dictionary) -> void:
	if state.status != "running" or state.has("pendingDeliberation"):
		return
	for actor in state.get("opponents", []):
		if state.time + 1e-9 < actor.nextActionAt:
			continue
		if Outcome.is_resolving_arena(ctx, state):
			break
		var ally = CardPlay.card_fighter(state, {"fighterId": actor.supportedId})
		if ally == null or ally.hp <= 0:
			continue
		actor.nextActionAt = state.time + Roster.INTERVAL[state.difficulty]
		_opponent_turn(ctx, state, actor, ally)

static func _opponent_turn(ctx: Config, state: Dictionary, actor: Dictionary, ally: Dictionary) -> void:
	# Only mutable world collections are shared. All inventory operations,
	# including replacements and the transient deliberation offer, are local.
	var session = actor.duplicate(true)
	for key in WORLD:
		session[key] = state[key]
	var decision = Policy.plan(ctx, session, ally, true)
	var play: Dictionary = decision.get("play", {})
	var kind = "cast"
	if play.is_empty():
		var exchange: Dictionary = decision.get("exchange", {})
		if exchange.is_empty():
			return
		if not CardPlay.redraw_stones(ctx, session, exchange.handId, exchange.stones):
			return
		kind = "redraw"
		play = {"cardId": exchange.cardId, "target": {}, "label": "換石"}
	else:
		if not CardPlay.play_card(ctx, session, play.handId, play.target, play.payment):
			return
		if session.has("pendingDeliberation"):
			var offer: Dictionary = session.pendingDeliberation
			var choice = Policy.choose_offer(ctx, session, ally, offer.candidates)
			CardPlay.choose_deliberation(session, offer, choice)
		if ctx.cards[play.cardId].target == "ground":
			session.items.back().casterId = actor.id
	for key in RESOURCES:
		if session.has(key):
			actor[key] = session[key]
	state.nextId = session.nextId
	var message = "%s：%s → %s" % [actor.name, ctx.cards[play.cardId].name, play.label]
	actor.lastAction = {"kind": kind, "time": state.time, "cardId": play.cardId, "target": play.target, "text": message}
	Feedback.arena_log(state, message)
