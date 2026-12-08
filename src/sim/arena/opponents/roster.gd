extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Deck = preload("res://src/sim/arena/rules/deck.gd")

const INTERVAL = {"easy": 6.0, "normal": 4.0, "hard": 2.0}

static func match_options(state: Dictionary) -> Dictionary:
	return {"supportedId": state.supportedId, "opponentCount": state.get("opponents", []).size(),
		"difficulty": state.get("difficulty", "normal")}

static func configure_match(ctx: Config, state: Dictionary, options: Dictionary) -> bool:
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
	Deck.shuffle_cards(assignment, eligible)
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
		Deck.initialize_cards(ctx, actor)
		next_id = actor.nextId
		opponents.append(actor)
	state.opponents = opponents
	state.nextId = next_id
	state.opponentOpeningId = first_id
	state.difficulty = options.difficulty
	state.supportedId = options.supportedId
	return true
