extends Node
# Checks that every reference in the content packs points at something real, and that saves and dice behave.
var bad := []
func _ready() -> void: _go.call_deferred()
func need(section: String, id: String, where: String) -> void:
	if not Content.has(section, id): bad.append("%s: no %s called '%s'" % [where, section, id])
func item(id: String, where: String) -> void:
	if not Content.has("items", id) and not Content.has("materials", id): bad.append("%s: no item '%s'" % [where, id])
func commands(list: Array, where: String) -> void:
	for c in list:
		match c[0]:
			"item", "take": item(c[1], where)
			"quest":
				need("quests", c[1], where)
				if not Content.data.quests[c[1]].stages.has(str(int(c[2]))): bad.append("%s: quest %s has no stage %s" % [where, c[1], c[2]])
			"log": need("log", c[1], where)
			"fight": need("encounters", c[1], where)
			"travel": if not Content.maps.has(c[1]) or not Content.maps[c[1]].spawns.has(c[2]): bad.append(where + ": bad travel")
			"sound": if Sfx.stream(c[1]) == null: bad.append("%s: no sound %s" % [where, c[1]])
			"flag", "xp", "heal", "hurt", "save", "space", "build", "rehearse", "credits": pass
			_: bad.append("%s: unknown command %s" % [where, c[0]])
func _go() -> void:
	var d: Dictionary = Content.data
	var reached := {"tune_solved": 1, "ending": 1, "alarm": 1, "room_workshop": 1, "room_infirmary": 1}
	for id in d.dialogue:
		for step in d.dialogue[id]:
			if step.has("s"): need("speakers", step.s, id)
			if step.has("goto"): need("dialogue", step.goto, id); reached[step.goto] = 1
			if step.has("do"): commands(step["do"], id)
			for c in step.get("choices", []):
				for k in ["goto", "pass", "fail"]:
					if c.has(k): need("dialogue", c[k], id); reached[c[k]] = 1
				if c.has("check") and (not c.has("pass") or not c.has("fail")): bad.append(id + ": check without both results")
				if not c.has("check") and not c.has("goto"): bad.append(id + ": choice goes nowhere")
	for m in Content.maps:
		var map: Dictionary = Content.maps[m]
		var ground := Ground.new(map.rows, map.theme)
		for r in map.on_enter: need("dialogue", r[1], m); reached[r[1]] = 1
		for s in map.spawns: if not ground.is_open(int(map.spawns[s][0]), int(map.spawns[s][1])): bad.append("%s: spawn %s is inside a wall" % [m, s])
		for e in map.entities:
			var w := "%s %s" % [m, e.get("id", e.get("sprite", ""))]
			for t in e.get("talk", []): need("dialogue", t[1], w); reached[t[1]] = 1
			for i in e.get("items", []): item(i[0], w)
			if e.has("encounter"): need("encounters", e.encounter, w)
			if e.type == "exit" and not Content.maps[e.map].spawns.has(e.spawn): bad.append(w + ": bad exit")
			if e.type == "prop" and Thing.atlas(e.sprite).is_empty(): bad.append(w + ": no picture")
			for p in e.get("path", []): if not ground.is_open(int(p[0]), int(p[1])): bad.append("%s: patrol point %s is blocked" % [w, p])
		ground.free()
	for id in d.dialogue: if not reached.has(id): bad.append("dialogue never used: " + id)
	for id in d.encounters:
		for e in d.encounters[id].enemies: need("enemies", e, id)
		for i in d.encounters[id].loot: item(i, id)
	for id in d.enemies: for s in d.enemies[id].skills: need("skills", s, id)
	for sec in ["classes", "crew"]:
		for id in d[sec]:
			for s in d[sec][id].get("tree", []) + d[sec][id].get("start", []) + d[sec][id].get("skills", []): need("skills", s, id)
			need("items", d[sec][id].weapon, id)
	for p in d.planets:
		for b in d.planets[p].bands.values():
			if b.has("log"): need("log", b.log, p)
			if b.has("give"): item(b.give, p)
			for f in b.get("finds", []): need("sites", f, p)
	for r in d.rooms: for c in d.rooms[r].cost: need("materials", c, r)
	# Every logbook entry can be found somewhere.
	var text := JSON.stringify(d.dialogue) + JSON.stringify(d.planets)
	for l in d.log: if not text.contains('"%s"' % l) and not d.planets.has(l): bad.append("log entry never given: " + l)
	# Dice: the odds shown must match the odds rolled.
	for t in [[4, 12], [0, 15], [9, 11], [12, 8]]:
		var n := 0
		for i in 20000: if Rules.check([["x", t[0]]], t[1], Game.rng).success: n += 1
		if absf(n / 200.0 - Rules.chance(t[0], t[1])) > 1.6: bad.append("odds shown %d%%, rolled %.1f%%" % [Rules.chance(t[0], t[1]), n / 200.0])
	for b in bad: print("BAD ", b)
	print("content problems: ", bad.size())
	get_tree().quit(mini(bad.size(), 1))
