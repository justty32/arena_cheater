extends RefCounted

const COLORS = {"yellow":"黃","blue":"藍","green":"綠","black":"黑","red":"紅"}
const TINTS = {"yellow":"f4d98c","blue":"abd6fa","green":"b6e3af","black":"c5b8ce","red":"f4a89a"}
const POSES = {"idle":"伺機而動","walk":"尋找對手","attack":"發起攻擊","hit":"受到攻擊","fallen":"倒地","airborne":"遭到擊飛","rising":"正在起身","block":"盾牌格擋","parry":"成功招架","dead":"已出局"}
const BUFFS = {"bloodlust":"殺紅眼","fury":"狂熱","haste":"興奮","weakness":"虛弱"}
const REASONS = {"not-started":"請先開始戰鬥。","finished":"戰鬥已結束。","resolving":"正在結算。","deliberation-pending":"請先選候選牌。","empty-deck":"沒有可抽的候選牌。","card-missing":"手牌已變動，請重新選牌。","target-required":"請選擇卡牌指定的目標。","target-missing":"找不到這位鬥士。","target-dead":"鬥士已陣亡。","target-full-health":"野性成長需要受傷的鬥士。","invalid-point":"無法辨識落點。","outside-arena":"落點超出場界。","out-of-range":"落點超出投擲射程。","empty-area":"圈內沒有存活鬥士。","insufficient-stones":"持有的魔法石不足。","invalid-payment":"支付不符，請調整選石。"}

static func reason(key: String) -> String:
	return REASONS.get(key,key)

static func cost(c: Dictionary) -> String:
	var parts: Array[String] = []
	if c.generic:
		parts.append("任意 %d"%c.generic)
	for col in COLORS:
		if c.colored.get(col,0):
			parts.append("%s %d"%[COLORS[col],c.colored[col]])
	return "＋".join(parts) if not parts.is_empty() else "免費"

static func payment(s: Dictionary) -> String:
	var parts: Array[String] = []
	if s.invalidSelection:
		return "石頭已變動，請重新選石"
	for col in s.missingColors:
		parts.append("缺%s %d"%[COLORS[col],s.missingColors[col]])
	if s.missingGeneric:
		parts.append("尚需任意色 %d"%s.missingGeneric)
	if s.excessCount:
		parts.append("請取消 %d 顆多選的石頭"%s.excessCount)
	return "已備妥，瞄準後確認或改選石頭" if s.valid else " · ".join(parts)

static func fighter(state: Dictionary,id: String) -> Dictionary:
	for f in state.fighters:
		if f.id == id:
			return f
	return {}

static func fighter_name(state: Dictionary,id: String) -> String:
	return fighter(state,id).get("name","鬥士")

static func result(state: Dictionary,alive: int,title: Label,summary: Label) -> void:
	var winner = state.get("winnerId")
	title.text = fighter_name(state,winner)+" 勝出" if winner else "本場平局"
	match state.get("resultReason"):
		"hp-ratio":
			summary.text = "時限裁決：剩餘生命比例最高。"
		"draw":
			summary.text = "時限裁決：最高剩餘生命比例同分。" if alive > 1 else "所有鬥士都已倒下。"
		_:
			summary.text = "你的鬥士站到了最後。" if winner == state.supportedId else "你的支持者未能勝出。"
	summary.text += "\n重試會保留起手牌與入場位置。"

static func details(f: Dictionary,state: Dictionary,engine) -> String:
	var active: Array[String] = []
	if f.hp > 0:
		for buff in f.buffs:
			active.append("%s %.1f秒"%[BUFFS.get(buff.kind,buff.kind),maxf(0,buff.until-state.time)])
		var dung = f.get("dungDamage")
		if dung and dung.nextTickAt <= dung.until+0.000001:
			active.append("持續傷害（每秒 1 點） %.1f秒"%maxf(0,dung.until-state.time))
		if f.get("rootedUntil",0) > state.time:
			active.append("定身（仍可攻防） %.1f秒"%(f.rootedUntil-state.time))
	var gear = "徒手" if f.weapon == "fists" else engine.cards[f.weapon].name
	if f.shield:
		gear += " ＋ 圓盾 · 正面格擋／短窗招架"
	if f.weapon == "bow":
		gear += " · %d 箭"%f.ammo
	if f.weapon == "club":
		gear += " · 耐久 %d"%f.durability
	var traits = {"wolf":"獵殺狂熱：擊殺後提升攻擊力","deer":"迅捷：速度 %.2f m/s"%f.speed,"elephant":"持木棍近戰加 %s 傷害"%engine.balance.get("elephantClubBonus",0),"bear":"厚實：生命上限 %s"%f.maxHp,"bull":"耐力：基礎體力上限 %s"%f.baseMaxStamina}
	var lines: Array[String] = [f.name+" · "+gear,POSES.get(f.pose,f.pose),"生命 %s / %s　體力 %d / %s"%[f.hp,f.maxHp,int(f.stamina),f.maxStamina]," · ".join(active) if active else "無附加狀態"]
	if traits.has(f.species):
		lines.append(traits[f.species])
	return "\n".join(lines)

static func delivery(s: Dictionary,engine) -> String:
	var t = s.get("latestThrow")
	if not t:
		return ""
	var impact = t.get("impact")
	var pickup = t.get("pickup")
	var disposable = t.itemKind in ["stone","pot","dung"]
	var msg = "暫停在途，續戰後繼續" if s.status == "paused" else "飛行中"
	if impact:
		match impact.reason:
			"fighter":
				msg = "命中%s · 傷害 %s"%[fighter_name(s,impact.fighterId),impact.get("damage",0)]
				if impact.get("dungApplied"):
					msg += " · 虛弱 5 秒、每秒 1 點持傷"
				if not disposable and not pickup:
					msg += " · 等待拾取"
			"item","ground":
				msg = "互撞" if impact.reason == "item" else "落地"
				msg += " · 已碎裂" if t.itemKind == "pot" else (" · 已消耗" if disposable else " · 等待拾取")
	if pickup:
		msg = msg.replace(" · 等待拾取","")+" · "+fighter_name(s,pickup.fighterId)+"拾取"
	return "最近投送　%s · %s"%[engine.cards[t.itemKind].name,msg]
