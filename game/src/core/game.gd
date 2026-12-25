extends Node
## Everything that gets saved, plus the small helpers that change it.

signal toast(text: String, color: Color)
signal changed
const SAVE_VERSION := 1
const PARTY_SIZE := 4
var s := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	fresh()


func fresh() -> void:
	s = {"version": SAVE_VERSION, "packs": Content.packs.duplicate(), "party": ["hero"], "units": {}, "items": {"patch_kit": 2}, "materials": {}, "credits": 80, "xp": 0,
		"flags": {}, "quests": {}, "log": [], "rooms": [], "planets": {}, "difficulty": "tactical", "dice": "full", "place": {"scene": "world", "map": "understudy", "spawn": "start"}, "stars": [], "playtime": 0.0, "drones": 6}


func create_hero(o: Dictionary) -> void:
	var c: Dictionary = Content.cls(o["class"])
	var bg: Dictionary = Content.data.backgrounds[o.background]
	var attrs: Dictionary = o.attrs.duplicate()
	for a in c.bonus:
		attrs[a] += int(c.bonus[a])
	attrs[bg.attr] += 1
	s.units.hero = {"id": "hero", "name": o.name, "class": o["class"], "background": o.background, "level": 1, "attrs": attrs, "skills": c.start.duplicate(), "points": 1,
		"equip": {"weapon": c.weapon, "armor": "vest", "gadget": "", "charm": ""}, "row": "front" if o["class"] == "breacher" else "back", "look": o.look.merged({"weapon": c.rig}, true), "hp": 0}
	heal("hero")
	match o.background:
		"clerk": s.credits += 60
		"hauler": give("ration_loaf", 2, true)
	for id in Content.data.crew:
		add_unit(id)


func add_unit(id: String) -> void:
	var c: Dictionary = Content.data.crew[id]
	s.units[id] = {"id": id, "name": c.name, "class": c["class"], "level": 1, "attrs": c.attrs.duplicate(), "skills": c.skills.duplicate(), "points": 0,
		"equip": {"weapon": c.weapon, "armor": c.armor, "gadget": "", "charm": ""}, "row": c.row, "look": c.look, "hp": 0}
	if c.has("showstopper"):
		s.units[id].showstopper = c.showstopper
	heal(id)


func hero() -> Dictionary: return s.units.get("hero", {})
func party() -> Array: return s.party.map(func(id): return s.units[id])
func heal(id: String) -> void: s.units[id].hp = Rules.stats(s.units[id]).hp
func heal_all() -> void:
	for id in s.units: heal(id)
	changed.emit()


func skill_tree(u: Dictionary) -> Array:
	return Content.data.crew[u.id].tree if Content.data.crew.has(u.id) and Content.data.crew[u.id].has("tree") else Content.cls(u["class"]).tree


func learn(u: Dictionary, id: String) -> bool:
	if u.points < 1 or u.skills.has(id) or u.level < int(Content.skill(id).get("level", 1)):
		return false
	u.points -= 1
	u.skills.append(id)
	changed.emit()
	return true


func give(id: String, n := 1, quiet := false) -> void:
	if Content.data.materials.has(id):
		s.materials[id] = int(s.materials.get(id, 0)) + n
		if not quiet:
			toast.emit("+%d %s" % [n, Content.data.materials[id].name], Color(Content.data.materials[id].color))
	else:
		s.items[id] = int(s.items.get(id, 0)) + n
		if not quiet:
			toast.emit("Found: %s%s" % [Content.item(id).name, " x%d" % n if n > 1 else ""], rarity_color(id))
	changed.emit()


func take(id: String, n := 1) -> bool:
	var bag: Dictionary = s.materials if Content.data.materials.has(id) else s.items
	if int(bag.get(id, 0)) < n:
		return false
	bag[id] = int(bag[id]) - n
	if bag[id] <= 0:
		bag.erase(id)
	changed.emit()
	return true


func rarity_color(id: String) -> Color:
	return Color(Content.data.rarities[int(Content.item(id).get("rarity", 0))].color)


func can_equip(u: Dictionary, id: String) -> bool:
	var it: Dictionary = Content.item(id)
	return it.slot != "use" and (not it.has("class") or it["class"] == u["class"] and u.id != "bao" or it["class"] == u.id)


func equip(u: Dictionary, id: String) -> void:
	var slot: String = Content.item(id).slot
	if not can_equip(u, id) or not take(id):
		return
	if u.equip[slot] != "":
		give(u.equip[slot], 1, true)
	u.equip[slot] = id
	u.hp = mini(u.hp, Rules.stats(u).hp)
	changed.emit()


func add_xp(n: int) -> Array:
	s.xp += n
	var ups := []
	var l := Rules.level_for(s.xp)
	for id in s.units:
		var u: Dictionary = s.units[id]
		while u.level < l:
			u.level += 1
			u.points += 1
			u.hp += 6
			if not ups.has(id) and s.party.has(id):
				ups.append(id)
	changed.emit()
	return ups


func flag(id: String) -> bool: return bool(s.flags.get(id, false))
func set_flag(id: String, v := true) -> void:
	s.flags[id] = v
	changed.emit()


func quest(id: String, stage: int) -> void:
	if int(s.quests.get(id, 0)) >= stage:
		return
	s.quests[id] = stage
	var q: Dictionary = Content.data.quests[id]
	if stage >= int(q.done):
		toast.emit("Done: " + q.name, Color("8fe08a"))
		add_xp(int(q.get("xp", 0)))
	else:
		toast.emit(("New: " if stage == 1 else "Updated: ") + q.name, Color("ffc65a"))
	changed.emit()


func log_entry(id: String) -> void:
	if s.log.has(id):
		return
	s.log.append(id)
	toast.emit("Logbook: " + Content.data.log[id].name, Color("d08bff"))
	add_xp(int(Content.data.log[id].get("xp", 10)))


## Conditions are short strings: "flag", "!flag", "class:fixer", "bg:clerk", "has:item", "quest:id:2", "party:bao", "room:lab".
func test(cond: Variant) -> bool:
	if cond == null:
		return true
	if cond is String:
		cond = [cond]
	for c: String in cond:
		var want := not c.begins_with("!")
		var p := c.trim_prefix("!").split(":")
		var ok := false
		match p[0]:
			"class": ok = hero().get("class", "") == p[1]
			"bg": ok = hero().get("background", "") == p[1]
			"has": ok = int(s.items.get(p[1], 0)) + int(s.materials.get(p[1], 0)) >= (int(p[2]) if p.size() > 2 else 1)
			"quest": ok = int(s.quests.get(p[1], 0)) >= int(p[2])
			"party": ok = s.party.has(p[1])
			"room": ok = s.rooms.has(p[1])
			_: ok = flag(p[0])
		if ok != want:
			return false
	return true


## Best person in the party for a skill check, and the bonuses they bring.
func best_for(attr: String, only := "") -> Dictionary:
	var best := {}
	for u in party():
		if only != "" and u.id != only:
			continue
		if best.is_empty() or int(u.attrs[attr]) > int(best.attrs[attr]):
			best = u
	return best


func check_mods(u: Dictionary, attr: String, extra := []) -> Array:
	return [[Content.data.attributes[attr].name, int(u.attrs[attr])], ["Training", int(u.level)]] + extra


func path(slot := "save") -> String: return "user://%s.json" % slot
func has_save(slot := "save") -> bool: return FileAccess.file_exists(path(slot))


func save(slot := "save") -> bool:
	if hero().is_empty():
		return false
	# Write to a temporary file first, so a crash can't ruin the old save.
	var f := FileAccess.open(path(slot) + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(s, "\t"))
	f.close()
	return DirAccess.rename_absolute(path(slot) + ".tmp", path(slot)) == OK


func load_save(slot := "save") -> bool:
	if not has_save(slot):
		return false
	var j = JSON.parse_string(FileAccess.get_file_as_string(path(slot)))
	if not j is Dictionary or not j.has("version") or int(j.version) > SAVE_VERSION:
		return false
	fresh()
	s.merge(j, true)
	# JSON has no whole numbers, so turn the counters back into them.
	for u in s.units.values():
		for k in ["level", "points", "hp"]:
			u[k] = int(u[k])
		for a in u.attrs:
			u.attrs[a] = int(u.attrs[a])
	for k in ["credits", "xp", "drones"]:
		s[k] = int(s[k])
	changed.emit()
	return true
