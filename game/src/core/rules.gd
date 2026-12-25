class_name Rules
## Dice and character math. No scenes in here, so tests can run it on its own.

const ATTRS := ["grit", "aim", "wits", "nerve", "charm"]
const XP_LEVELS := [0, 0, 120, 300, 560]
const MAX_LEVEL := 4


static func roll(dice: String, rng: RandomNumberGenerator) -> Dictionary:
	var p := dice.split("d")
	var rolls := []
	var total := 0
	for i in int(p[0]):
		var r := rng.randi_range(1, int(p[1]))
		rolls.append(r)
		total += r
	return {"dice": dice, "rolls": rolls, "total": total}


static func average(dice: String) -> float:
	var p := dice.split("d")
	return int(p[0]) * (int(p[1]) + 1) / 2.0


## A skill check against a target number. mods is a list of [label, value].
static func check(mods: Array, target: int, rng: RandomNumberGenerator) -> Dictionary:
	var die := rng.randi_range(1, 20)
	var total := die
	for m in mods:
		total += int(m[1])
	return {"die": die, "mods": mods, "total": total, "target": target, "success": (total >= target or die == 20) and die != 1, "crit": die == 20, "fumble": die == 1}


static func chance(bonus: int, target: int) -> int:
	return clampi(21 - (target - bonus), 1, 19) * 5


static func attribute_from_dice(total: int) -> int:
	return clampi(int(ceil((total - 4) / 2.0)), 0, 4)


static func sum(mods: Array) -> int:
	var t := 0
	for m in mods:
		t += int(m[1])
	return t


## Adds up level, gear and passive skills for a party member.
static func stats(u: Dictionary) -> Dictionary:
	var c: Dictionary = Content.cls(u["class"])
	var s := {"hp": int(c.hp) + int(u.attrs.grit) * 2 + (int(u.level) - 1) * 6, "def": 10 + int(ceil(int(u.attrs.nerve) / 2.0)), "speed": int(c.speed), "hit": int(u.level), "damage": int(u.level) - 1}
	for slot in u.equip:
		var id: String = u.equip[slot]
		if id == "":
			continue
		var it: Dictionary = Content.item(id)
		s.hp += int(it.get("hp", 0))
		s.def += int(it.get("def", 0))
		s.speed += int(it.get("speed", 0))
		s.damage += int(it.get("damage", 0))
		if slot != "weapon":
			s.hit += int(it.get("hit", 0))
	for id in u.skills:
		var p: Dictionary = Content.skill(id).get("passive", {})
		for k in p:
			s[k] += int(p[k])
	return s


static func level_for(xp: int) -> int:
	var l := 1
	while l < MAX_LEVEL and xp >= XP_LEVELS[l + 1]:
		l += 1
	return l
