extends "res://src/Core/arena_throws.gd"

const Policy = preload("res://src/Core/arena_opponent_policy.gd")
const INTERVAL = {"easy": 6.0, "normal": 4.0, "hard": 2.0}
const RESOURCES = ["hand", "stones", "deck", "discard", "randomState", "knownUpcomingCount",
	"redrawAvailableAt", "latestThrow", "nextId"]
const WORLD = ["fighters", "items", "traps", "arrows", "effects", "logs", "time", "status", "nextId"]

func match_options(state: Dictionary) -> Dictionary:
	return {"supportedId": state.supportedId, "opponentCount": state.get("opponents", []).size(),
		"difficulty": state.get("difficulty", "normal")}

func configure_match(state: Dictionary, options: Dictionary) -> bool:
	if state.get("status") != "ready" or options.size() != 3 or not options.has_all(["supportedId", "opponentCount", "difficulty"]):
		return false
	var count = options.opponentCount
	if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(count) or floorf(count) != count or count < 0 or count > 6:
		return false
	if not options.difficulty is String or not INTERVAL.has(options.difficulty) or not options.supportedId is String:
		return false
	var eligible: Array = []
	for fighter in state.fighters:
		if fighter.id != options.supportedId:
			eligible.append(fighter.id)
	if eligible.size() != state.fighters.size() - 1 or count > eligible.size():
		return false
	var seed_bits = int(fmod(float(state.seed), 4294967296.0)) if is_finite(float(state.seed)) else 0
	var assignment = {"randomState": (seed_bits ^ 0x51ed270b) & 0xffffffff}
	_shuffle_cards(assignment, eligible)
	# Ready-state reconfiguration replaces the previous opening inventories.
	var first_id: int = state.get("opponentOpeningId", state.nextId)
	var next_id = first_id
	var opponents: Array = []
	for i in range(int(count)):
		var actor = {"id": "wizard-%d" % (i + 1), "name": "巫師%d" % (i + 1),
			"supportedId": eligible[i], "nextActionAt": INTERVAL[options.difficulty], "lastAction": {},
			"randomState": (seed_bits ^ ((i + 1) * 0x85ebca6b)) & 0xffffffff,
			"hand": [], "stones": [], "deck": [], "discard": [], "knownUpcomingCount": 0,
			"supportKillRewardStones": 0, "redrawAvailableAt": 0.0, "nextId": next_id}
		initialize_cards(actor)
		next_id = actor.nextId
		opponents.append(actor)
	state.opponents = opponents
	state.nextId = next_id
	state.opponentOpeningId = first_id
	state.difficulty = options.difficulty
	state.supportedId = options.supportedId
	return true

func advance_opponents(state: Dictionary) -> void:
	if state.status != "running" or state.has("pendingDeliberation"):
		return
	for actor in state.get("opponents", []):
		if state.time + 1e-9 < actor.nextActionAt:
			continue
		if is_resolving_arena(state):
			break
		var ally = _card_fighter(state, {"fighterId": actor.supportedId})
		if ally == null or ally.hp <= 0:
			continue
		actor.nextActionAt = state.time + INTERVAL[state.difficulty]
		_opponent_turn(state, actor, ally)

func _opponent_turn(state: Dictionary, actor: Dictionary, ally: Dictionary) -> void:
	# Only mutable world collections are shared. All inventory operations,
	# including replacements and the transient deliberation offer, are local.
	var session = actor.duplicate(true)
	for key in WORLD:
		session[key] = state[key]
	var decision = Policy.plan(self, session, ally, true)
	var play: Dictionary = decision.get("play", {})
	var kind = "cast"
	if play.is_empty():
		var exchange: Dictionary = decision.get("exchange", {})
		if exchange.is_empty():
			return
		if not redraw_stones(session, exchange.handId, exchange.stones):
			return
		kind = "redraw"
		play = {"cardId": exchange.cardId, "target": {}, "label": "換石"}
	else:
		if not play_card(session, play.handId, play.target, play.payment):
			return
		if session.has("pendingDeliberation"):
			var offer: Dictionary = session.pendingDeliberation
			var choice = Policy.choose_offer(self, session, ally, offer.candidates)
			choose_deliberation(session, offer, choice)
		if cards[play.cardId].target == "ground":
			session.items.back().casterId = actor.id
	for key in RESOURCES:
		if session.has(key):
			actor[key] = session[key]
	state.nextId = session.nextId
	var message = "%s：%s → %s" % [actor.name, cards[play.cardId].name, play.label]
	actor.lastAction = {"kind": kind, "time": state.time, "cardId": play.cardId, "target": play.target, "text": message}
	arena_log(state, message)
