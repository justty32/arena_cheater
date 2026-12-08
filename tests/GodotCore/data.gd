extends RefCounted

const FIXTURES = "res://tests/GodotCore/Fixtures/"
const BALANCE_PATH = "res://src/arena/data/arena-balance.json"
var engine
var test

func _init(core, harness) -> void:
	engine = core
	test = harness

func tests() -> Array[Callable]:
	return [approved_balance_and_card_copy, balance_rejections, damage_format]

func approved_balance_and_card_copy() -> bool:
	test.deep_equal(engine.balance, test.load_fixture(FIXTURES + "balance.json"), "approved numeric and boolean values")
	var descriptions: Dictionary = test.load_fixture(FIXTURES + "descriptions.json")
	test.equal(descriptions.size(), engine.cards.size(), "description fixture covers full catalog")
	for id in descriptions:
		test.equal(engine.cards[id].description, descriptions[id], id + " original card text")
	test.deep_equal([[engine.cards["lightning-rain"].areaRadius, engine.cards["lightning-rain"].damage],
		[engine.cards["divine-wrath"].areaRadius, engine.cards["divine-wrath"].damage]], [[1.5, 1], [2.5, 3]], "area radius and damage")
	test.check(not engine.cards.stone.has("damage"), "stone card omits optional spell damage")
	return true

func balance_rejections() -> bool:
	var source: Dictionary = test.load_fixture(BALANCE_PATH)
	var accepted: Dictionary = engine.load_balance(source)
	test.check(accepted.wolfHp is float or accepted.wolfHp is int, "numeric HP")
	test.equal(accepted.throwPotBypassDefense, true, "boolean defense flag")
	for bad in [null, [], {}, {"contract": "other"}]:
		test.equal(engine.load_balance(bad), {}, "malformed table")
	for variant in ["duplicate", "missing", "id", "unit", "bool", "nan", "infinity", "negative",
			"fractional count", "zero duration", "schema", "columns", "null row", "extra property"]:
		var sample: Dictionary = source.duplicate(true)
		match variant:
			"duplicate":
				sample.rows.append(sample.rows[0])
			"missing":
				sample.rows.pop_front()
			"id":
				sample.rows[0].id = "not-a-parameter"
			"unit":
				sample.rows[0].unit = "count"
			"bool":
				sample.rows[0].value = true
			"nan":
				sample.rows[0].value = NAN
			"infinity":
				sample.rows[0].value = INF
			"negative":
				sample.rows[0].value = -1
			"fractional count", "zero duration":
				var id: String = "weapon.bow.ammo" if variant == "fractional count" else "buff.fury.duration"
				for row in sample.rows:
					if row.id == id:
						row.value = 2.5 if variant == "fractional count" else 0
			"schema":
				sample.schema_version = 1
			"columns":
				sample.columns = []
			"null row":
				sample.rows = [null]
			"extra property":
				sample.rows[0].extra = 1
		test.equal(engine.load_balance(sample), {}, "reject " + variant)
	return true

func damage_format() -> bool:
	var actual: Array = []
	for amount in [9.72, 9.7, 10.0, 0.01, 0.0, 1.2000000000000028, 0.001]:
		actual.append(engine.format_hp(amount))
	test.equal(actual, ["9.72", "9.7", "10", "0.01", "0", "1.2", "0"], "hundredth precision and positive sub-hundredth damage")
	var state: Dictionary = engine.create_arena(1)
	var target: Dictionary = state.fighters[0]
	target.merge({"x": 0.0, "y": 0.0, "facing": 0.0}, true)
	engine.damage_fighter(state, target, 0.001, {"x": 1.0, "y": 0.0})
	test.near(target.hp, target.maxHp - 0.01, "positive sub-hundredth applied damage")
	engine.damage_fighter(state, target, 0.0, {"x": 1.0, "y": 0.0})
	test.near(target.hp, target.maxHp - 0.01, "zero damage remains zero")
	return true
