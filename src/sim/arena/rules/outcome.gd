extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")
const Feedback = preload("res://src/sim/arena/rules/feedback.gd")

static func is_resolving_arena(ctx: Config, state: Dictionary) -> bool:
	return state.time >= ctx.balance.matchDuration or state.fighters.filter(func(f): return f.hp > 0).size() <= 1

static func compare_hp(a: Dictionary, b: Dictionary) -> int:
	return roundi(a.hp * 100) * roundi(b.maxHp * 100) - roundi(b.hp * 100) * roundi(a.maxHp * 100)

static func finish(state: Dictionary, alive: Array) -> void:
	state.status = "finished"
	var leaders = alive
	if alive.size() > 1:
		var best: Dictionary = alive[0]
		for fighter in alive:
			if compare_hp(fighter, best) > 0:
				best = fighter
		leaders = alive.filter(func(f): return compare_hp(f, best) == 0)
	if leaders.size() != 1:
		state.erase("winnerId")
		state.resultReason = "draw"
		Feedback.arena_log(state, "時限裁決：最高剩餘生命比例同分，本場平局" if alive.size() > 1 else "本場平局")
	else:
		var winner: Dictionary = leaders[0]
		state.winnerId = winner.id
		state.resultReason = "last-survivor" if alive.size() == 1 else "hp-ratio"
		Feedback.arena_log(state, winner.name + " 贏得競技場！" if alive.size() == 1 else "時限裁決：剩餘生命比例最高，%s 勝出" % winner.name)
