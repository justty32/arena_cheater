extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Stones = preload("res://src/sim/arena/rules/stones.gd")
const Deck = preload("res://src/sim/arena/rules/deck.gd")

const SPECIES = [
	["wolf", "灰牙・狼鬥士", "#75b6c7"], ["bear", "鐵掌・熊鬥士", "#c9956c"],
	["elephant", "碎岩・象鬥士", "#a2a6bc"], ["bull", "赤角・牛鬥士", "#bd7773"],
	["porcupine", "棘背・豪豬鬥士", "#bca96f"], ["snake", "青鱗・蛇鬥士", "#86b18b"],
	["deer", "暮枝・鹿鬥士", "#d3b58f"],
]

static func create_arena(ctx: Config, seed_value: Variant = 73021) -> Dictionary:
	if ctx.balance.is_empty():
		return {}
	# JS keeps the original Number in state.seed, but both RNG streams use ToUint32.
	var seed_number: float = float(seed_value)
	var seed_bits: int = int(fmod(seed_number, 4294967296.0)) & 0xffffffff if is_finite(seed_number) else 0
	var entry = {"randomState": seed_bits}
	var gates = [1, 2, 3, 4, 5, 6, 7]
	for i in range(gates.size() - 1, 0, -1):
		var j = floori(Stones.random(entry) * (i + 1))
		var gate = gates[i]
		gates[i] = gates[j]
		gates[j] = gate
	var fighters: Array = []
	for i in range(SPECIES.size()):
		var spec: Array = SPECIES[i]
		var kind: String = spec[0]
		var hp: float = ctx.balance[kind + "Hp"]
		var stamina: float = ctx.balance[kind + "Stamina"]
		var angle: float = -PI / 2.0 + gates[i] * PI / 4.0
		fighters.append({"id": "fighter-%d" % i, "species": kind, "name": spec[1], "color": spec[2],
			"hp": hp, "maxHp": hp, "stamina": stamina, "baseMaxStamina": stamina, "maxStamina": stamina,
			"speed": ctx.balance[kind + "Speed"], "attack": ctx.balance[kind + "Attack"], "radius": ctx.balance[kind + "Radius"],
			"x": cos(angle) * ctx.balance.entryRadius, "y": sin(angle) * ctx.balance.entryRadius, "facing": angle + PI,
			"weapon": "fists", "shield": false, "pose": "idle", "poseUntil": 0.0, "lastAttack": -10.0,
			"lastMoved": -10.0, "nextAttack": Stones.random(entry) * ctx.balance.entryAttackJitter, "buffs": [],
			"ammo": 0, "durability": 0, "parryUntil": 0.0, "nextParry": 0.0})
	var state = {"seed": seed_value, "time": 0.0, "accumulator": 0.0, "status": "ready", "speed": 1.0,
		"fighters": fighters, "items": [], "traps": [], "arrows": [], "effects": [],
		"logs": ["七位鬥士已入場。選擇你的支持者，準備暗中出手。"], "hand": [], "stones": [],
		"randomState": seed_bits ^ 0x9e3779b9, "deck": [], "discard": [],
		"redrawAvailableAt": 0.0, "knownUpcomingCount": 0, "supportedId": fighters[0].id,
		"supportKillRewardStones": 0, "nextId": 1}
	Deck.initialize_cards(ctx, state)
	return state
