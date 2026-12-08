extends Label
## Read-only opponent information. Player resources stay in the hand panel.

const TEXT = preload("res://src/ui/arena/arena_text.gd")


func present(state: Dictionary) -> void:
	var lines := PackedStringArray()
	for actor in state.get("opponents", []):
		var fighter := TEXT.fighter(state, actor.supportedId)
		var status := " · 退出介入" if not fighter.is_empty() and fighter.hp <= 0.0 else ""
		var action: Dictionary = actor.get("lastAction", {})
		var last_action: String = action.get("text", "尚未行動")
		lines.append("%s · 支持 %s%s\n%d 張牌／%d 顆石\n最近行動：%s" % [
			actor.name, fighter.get("name", "鬥士"), status,
			actor.hand.size(), actor.stones.size(), last_action,
		])
	var summary := "\n\n".join(lines) if not lines.is_empty() else "本場無對手巫師"
	if text != summary:
		text = summary


static func result_summary(state: Dictionary) -> String:
	var winner_id: Variant = state.get("winnerId")
	if not winner_id:
		return "賭客結果：平局"
	var winners := PackedStringArray()
	if state.supportedId == winner_id:
		winners.append("你")
	for actor in state.get("opponents", []):
		if actor.supportedId == winner_id:
			winners.append(actor.name)
	if winners.is_empty():
		return "賭客結果：勝出的鬥士無人支持"
	return "勝出的賭客：%s" % "、".join(winners)
