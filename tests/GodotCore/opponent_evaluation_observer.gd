extends RefCounted
## Public-state observations. Candidate probes are read-only and run outside advance timing.

const PLAYER_KEYS = ["hand", "stones", "deck", "discard", "randomState",
	"knownUpcomingCount", "redrawAvailableAt", "latestThrow", "pendingDeliberation",
	"supportKillRewardStones"]
var core

func _init(engine) -> void:
	core = engine

func player_snapshot(state: Dictionary) -> Dictionary:
	var snapshot: Dictionary = {}
	for key in PLAYER_KEYS:
		if state.has(key):
			snapshot[key] = state[key]
	return snapshot.duplicate(true)

func player_resources_intact(opening: Dictionary, state: Dictionary) -> bool:
	for key in PLAYER_KEYS:
		if key not in ["stones", "randomState", "supportKillRewardStones"]:
			if state.has(key) != opening.has(key) or state.get(key) != opening.get(key):
				return false
	var rewards: int = state.supportKillRewardStones - opening.supportKillRewardStones
	var stones: Array = opening.stones
	var actual: Array = state.stones
	if rewards < 0 or actual.size() != stones.size() + rewards or actual.slice(0, stones.size()) != stones:
		return false
	var predicted = {"stones": [], "randomState": opening.randomState, "nextId": 1}
	core.draw_stones(predicted, rewards)
	var observed: Array = actual.slice(stones.size())
	if state.randomState != predicted.randomState:
		return false
	var previous_id: int = stones.back().id if not stones.is_empty() else 0
	for index in observed.size():
		if observed[index].color != predicted.stones[index].color or observed[index].id <= previous_id:
			return false
		previous_id = observed[index].id
	return true

func empty_counts() -> Dictionary:
	return {"decisionTurns": 0, "casts": 0, "redraws": 0, "noAction": 0,
		"blockedByDeath": 0, "blockedByResolution": 0, "unclassifiedDue": 0,
		"malformedActionRecords": 0, "skipsWithProbedAlternative": 0,
		"redrawsWithProbedAlternative": 0, "idleWithProbedAlternative": 0}

func add_counts(total: Dictionary, counts: Dictionary) -> void:
	for key in counts:
		total[key] = total.get(key, 0) + counts[key]

func new_actor(actor: Dictionary) -> Dictionary:
	return {"id": actor.id, "supportedId": actor.supportedId, "counts": empty_counts(),
		"castByCard": {}, "castByTargetKind": {}, "redrawByCard": {},
		"firstCastAt": null, "lastObservedAt": null, "probedAlternativeByCard": {}}

func before_decision(actor: Dictionary) -> Dictionary:
	return {"actor": actor, "dueAt": actor.nextActionAt, "hand": actor.hand.duplicate(),
		"stones": actor.stones.duplicate(), "deck": actor.deck.duplicate(),
		"discard": actor.discard.duplicate(), "knownUpcomingCount": actor.knownUpcomingCount}

func observe_due(before: Array, state: Dictionary, fighters: Dictionary, tracked: Dictionary) -> void:
	for prior in before:
		var actor: Dictionary = prior.actor
		var sample: Dictionary = tracked[actor.id]
		var counts: Dictionary = sample.counts
		var ally: Dictionary = fighters[actor.supportedId]
		if actor.nextActionAt <= prior.dueAt:
			if ally.hp <= 0:
				counts.blockedByDeath += 1
			elif core.is_resolving_arena(state) or state.status != "running":
				counts.blockedByResolution += 1
			else:
				counts.unclassifiedDue += 1
			continue

		counts.decisionTurns += 1
		var action: Dictionary = actor.lastAction
		var kind: String = ""
		if action.get("time") != sample.lastObservedAt:
			sample.lastObservedAt = action.get("time")
			kind = action.get("kind", "")
			if not core.cards.has(action.get("cardId")) or not action.get("target") is Dictionary:
				counts.malformedActionRecords += 1
				continue
			match kind:
				"cast":
					counts.casts += 1
					_bump(sample.castByCard, action.cardId)
					_bump(sample.castByTargetKind, core.cards[action.cardId].target)
					if sample.firstCastAt == null:
						sample.firstCastAt = action.time
					continue
				"redraw":
					counts.redraws += 1
					_bump(sample.redrawByCard, action.cardId)
				_:
					counts.malformedActionRecords += 1
					continue
		else:
			counts.noAction += 1

		if state.status != "running" or core.is_resolving_arena(state) or ally.hp <= 0:
			continue
		var alternative: String = _probed_alternative(prior, state, ally)
		if alternative != "":
			counts.skipsWithProbedAlternative += 1
			_bump(sample.probedAlternativeByCard, alternative)
			if kind == "redraw":
				counts.redrawsWithProbedAlternative += 1
			else:
				counts.idleWithProbedAlternative += 1

func _bump(histogram: Dictionary, key: String) -> void:
	histogram[key] = histogram.get(key, 0) + 1

func _probed_alternative(prior: Dictionary, state: Dictionary, ally: Dictionary) -> String:
	# Prior inventory is paired with the live field after that tick. Other actors in
	# that tick may have changed the field. This is a comparative proxy for options,
	# not a report of attempted or rejected core commands.
	var view = {"status": state.status, "time": state.time, "fighters": state.fighters,
		"hand": prior.hand, "stones": prior.stones, "deck": prior.deck, "discard": prior.discard}
	for card_instance in prior.hand:
		var card: Dictionary = core.cards[card_instance.cardId]
		var payment = core.find_payment(view, card.cost)
		if payment == null:
			continue
		for target in _probe_targets(card, prior, ally, state):
			if core.validate_card_play(view, card_instance.id, target, payment).ok:
				return card.id
	return ""

func _probe_targets(card: Dictionary, prior: Dictionary, ally: Dictionary, state: Dictionary) -> Array:
	if card.target == "self":
		return [] if card.id == "intuition" and prior.knownUpcomingCount > 0 else [{}]
	if card.id == "growth":
		return [{"fighterId": ally.id}] if ally.hp < ally.maxHp else []
	if card.id == "bloodlust":
		return [] if core.has_buff(ally, "bloodlust") else [{"fighterId": ally.id}]
	if card.target == "ground" and not core.throw_profiles[card.id].disposable:
		var point = {"x": ally.x, "y": ally.y}
		if not core.can_equip(ally, card.id):
			return []
		var first = core.preview_throw_contact(card, point, state.fighters)
		return [point] if first == null or (first.id == ally.id and core.throw_profiles[card.id].damage == 0) else []

	var targets: Array = []
	for enemy in state.fighters:
		if enemy.hp <= 0 or enemy.id == ally.id:
			continue
		var point = {"x": enemy.x, "y": enemy.y}
		match card.target:
			"fighter":
				targets.append({"fighterId": enemy.id})
			"area":
				if not core.area_spell_targets(state.fighters, card, point).has(ally):
					targets.append(point)
			"trap":
				if core.distance(point, ally) > core.spike_pit_radius + ally.radius:
					if not state.traps.any(func(trap): return core.distance(trap, point) < core.spike_pit_radius):
						targets.append(point)
			"ground":
				var first = core.preview_throw_contact(card, point, state.fighters)
				if first != null and first.id == enemy.id:
					targets.append(point)
	return targets

func latency(samples: Array, keep_samples: bool = true) -> Dictionary:
	var result = {"n": samples.size(), "p95": null, "p99": null, "max": null}
	if keep_samples:
		result.samples = samples
	if samples.is_empty():
		return result
	var sorted: Array = samples.duplicate()
	sorted.sort()
	result.p95 = sorted[ceili(sorted.size() * 0.95) - 1]
	result.p99 = sorted[ceili(sorted.size() * 0.99) - 1]
	result.max = sorted.back()
	return result

func summarize(cases: Array) -> Array:
	var groups: Dictionary = {}
	for record in cases:
		var key: String = "%d/%s" % [record.opponentCount, record.difficulty]
		if not groups.has(key):
			groups[key] = {"configuration": key, "matches": 0, "finished": 0, "simSeconds": 0.0,
				"playerSupportWins": 0, "opponentSupportWins": 0, "draws": 0, "counts": empty_counts(),
				"castByCard": {}, "windowSamples": [], "dueSamples": [], "dueByCount": {}}
		var group: Dictionary = groups[key]
		group.matches += 1
		if record.status != "finished":
			continue
		group.finished += 1
		group.simSeconds += record.simSeconds
		if record.winnerId == null:
			group.draws += 1
		elif record.winnerId == record.playerSupport:
			group.playerSupportWins += 1
		elif not record.winningSupporters.is_empty():
			group.opponentSupportWins += 1
		add_counts(group.counts, record.totals)
		for actor in record.opponents:
			add_counts(group.castByCard, actor.castByCard)
		group.windowSamples.append_array(record.timing.window_2s_us.samples)
		group.dueSamples.append_array(record.timing.due_tick_us.samples)
		for count in record.timing.due_tick_by_actors_us:
			if not group.dueByCount.has(count):
				group.dueByCount[count] = []
			group.dueByCount[count].append_array(record.timing.due_tick_by_actors_us[count].samples)

	for group in groups.values():
		group.distinctCastCards = group.castByCard.size()
		group.window_2s_us = latency(group.windowSamples, false)
		group.due_tick_us = latency(group.dueSamples, false)
		group.erase("windowSamples")
		group.erase("dueSamples")
		for count in group.dueByCount:
			group.dueByCount[count] = latency(group.dueByCount[count], false)
	return groups.values()
