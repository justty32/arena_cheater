extends RefCounted

const Config = preload("res://src/sim/arena/config.gd")

static func is_two_handed(weapon: String) -> bool:
	return weapon == "club" or weapon == "bow"

static func can_equip(fighter: Dictionary, weapon: String) -> bool:
	if fighter.hp <= 0 or weapon == "fists":
		return false
	if weapon == "shield":
		return not fighter.shield and not is_two_handed(fighter.weapon)
	return fighter.weapon == "fists" and (not is_two_handed(weapon) or not fighter.shield)

static func equip(ctx: Config, fighter: Dictionary, weapon: String) -> void:
	if not can_equip(fighter, weapon):
		return
	if weapon == "shield":
		fighter.shield = true
		return
	fighter.weapon = weapon
	fighter.ammo = ctx.balance.bowAmmo if weapon == "bow" else 0
	fighter.durability = ctx.balance.clubDurability if weapon == "club" else 0
