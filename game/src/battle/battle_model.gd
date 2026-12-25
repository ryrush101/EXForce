class_name BattleModel
extends RefCounted
## The whole fight as data. Every action returns a list of events that the 3D stage plays back.

const TYPES := ["kinetic", "heat", "arc", "sonic", "corrosive"]
var units := []
var rng := RandomNumberGenerator.new()
var spotlight := 0
var cue := []
var cue_step := 0
var turn := 0
var stage := "moor"
var story := false
var active := {}
var tally := {"types": {}, "skills": {}, "cues": 0, "breaks": 0, "crits": 0, "turns": 0, "taken": 0, "downs": 0, "shows": 0}


func setup(party: Array, enemies: Array, opts := {}) -> void:
	rng.seed = opts.get("seed", randi())
	stage = opts.get("stage", "moor")
	story = opts.get("story", false)
	spotlight = opts.get("spotlight", 0)
	for u in party:
		var s := Rules.stats(u)
		var c: Dictionary = Content.cls(u["class"])
		var skills := ["attack"]
		for id in u.skills:
			if Content.skill(id).kind != "passive":
				skills.append(id)
		_add({"id": u.id, "name": u.name, "side": 0, "attrs": u.attrs, "hp": mini(int(u.hp), s.hp), "max": s.hp, "def": s.def, "hit": s.hit, "damage": s.damage, "speed": s.speed,
			"weapon": u.equip.weapon, "skills": skills, "show": u.get("showstopper", c.showstopper), "row": u.get("row", "front"), "shield": 0, "shield_max": 0, "weak": [], "look": u.get("look", {})})
	for e in enemies:
		_add_enemy(e)
	for u in units:
		u.time = float(rng.randi_range(1, 20)) + 40.0 - u.speed * 4.0
	_new_cue()


func _add(u: Dictionary) -> void:
	u.key = units.size()
	u.time = 0.0
	u.status = {}
	u.uses = {}
	u.ap = 0
	units.append(u)


func _add_enemy(id: String) -> Dictionary:
	var e: Dictionary = Content.enemy(id)
	var n := 1
	for u in units:
		if u.id == id:
			n += 1
	var hp := int(e.hp) if story else int(e.hp * 1.15)
	var u := {"id": id, "name": e.name + ("" if n == 1 else " " + "ABCDEFGH"[n - 1]), "side": 1, "hp": hp, "max": hp, "def": int(e.def), "hit": int(e.hit) + (-2 if story else 1), "damage": int(e.damage) + (0 if story else 2),
		"speed": int(e.speed), "skills": e.skills.duplicate(), "row": e.row, "shield": int(e.shield), "shield_max": int(e.shield), "weak": e.weak.duplicate(), "rig": e.rig, "boss": e.get("boss", false), "phase": e.get("phase", {})}
	_add(u)
	return u


func alive(side := -1) -> Array:
	return units.filter(func(u): return u.hp > 0 and (side < 0 or u.side == side))


func winner() -> int:
	if alive(1).is_empty(): return 0
	if alive(0).is_empty(): return 1
	return -1


## Upcoming turn order, for the timeline display.
func forecast(count := 9) -> Array:
	var sim := []
	for u in alive():
		sim.append([u.time, u.key, u])
	var out := []
	while out.size() < count and not sim.is_empty():
		sim.sort()
		out.append(sim[0][2])
		sim[0][0] += _delay(sim[0][2], 2)
	return out


func _delay(u: Dictionary, spent: int) -> float:
	return 70.0 - u.speed * 4.0 + spent * 8.0


func next_turn() -> Array:
	var ev := []
	var order := alive()
	order.sort_custom(func(a, b): return a.time < b.time or (a.time == b.time and a.key < b.key))
	active = order[0]
	turn += 1
	var base: float = active.time
	for u in units:
		u.time -= base
	active.ap = 3
	active.spent = 0
	if active.status.has("haste"):
		active.ap += 1
	ev.append({"t": "turn", "unit": active})
	if active.status.has("broken"):
		active.status.erase("broken")
		active.shield = active.shield_max
		ev.append({"t": "reshield", "unit": active})
	if active.status.has("burn"):
		_hurt(ev, active, rng.randi_range(2, 5), "heat", "Burning")
	if active.hp > 0 and active.status.has("turret"):
		var foes := alive(1 - active.side)
		if not foes.is_empty():
			var t: Dictionary = foes[rng.randi() % foes.size()]
			ev.append({"t": "turret", "unit": active, "target": t})
			_shield_hit(ev, t, "kinetic", 1)
			_hurt(ev, t, rng.randi_range(1, 8), "kinetic", "Kevin")
	for s in active.status.keys():
		active.status[s] -= 1
		if active.status[s] <= 0:
			active.status.erase(s)
	if turn % 9 == 0 and cue_step == 0:
		_new_cue()
		ev.append({"t": "cue_new"})
	if active.side == 0:
		tally.turns += 1
	return ev


func end_turn() -> Array:
	active.time = _delay(active, int(active.get("spent", 0)))
	return []


func definition(id: String, u := {}) -> Dictionary:
	if Content.has("items", id):
		var d: Dictionary = Content.item(id).duplicate()
		d.cost = 1
		d.item = id
		d.id = id
		return d
	var s: Dictionary = Content.skill(id).duplicate()
	s.id = id
	if s.get("weapon", false):
		var w: Dictionary = Content.item(u.weapon)
		for k in ["dice", "type", "reach", "attr", "anim", "fx"]:
			s[k] = w[k]
		s.acc = w.get("hit", 0)
		s.shield = 1
		s.label = w.name
	return s


## Why an action can't be used right now, or "" if it can.
func blocked(u: Dictionary, id: String) -> String:
	var s := definition(id, u)
	if s.get("showstopper", false):
		if spotlight < 100:
			return "Needs a full Spotlight meter"
		if s.target == "enemies" or s.target == "enemy" or s.target == "allies":
			return ""
	if u.ap < int(s.get("cost", 0)):
		return "Not enough action points"
	if s.has("uses") and int(u.uses.get(id, 0)) >= int(s.uses):
		return "Used up for this fight"
	if s.get("reach", "") == "melee" and u.row == "back":
		return "Move to the front row first"
	if targets(u, id).is_empty():
		return "No valid target"
	return ""


func targets(u: Dictionary, id: String) -> Array:
	var s := definition(id, u)
	match s.target:
		"self":
			return [u]
		"ally", "allies":
			if s.get("revives", false):
				return units.filter(func(x): return x.side == u.side)
			return alive(u.side)
		"fallen":
			return units.filter(func(x): return x.side == u.side and x.hp <= 0)
		"enemy", "enemies":
			var foes := alive(1 - u.side)
			if s.target == "enemies":
				return foes
			var taunts := foes.filter(func(x): return x.status.has("taunt"))
			if not taunts.is_empty():
				return taunts
			if s.get("reach", "") == "melee":
				var front := foes.filter(func(x): return x.row == "front")
				if not front.is_empty():
					return front
			return foes
	return []


## Every bonus and penalty behind an attack roll, plus the odds.
func preview(u: Dictionary, id: String, t: Dictionary) -> Dictionary:
	var s := definition(id, u)
	var mods := []
	if u.side == 0 and s.has("attr"):
		mods.append([Content.data.attributes[s.attr].name, int(u.attrs[s.attr])])
	mods.append(["Training", int(u.hit)])
	if s.get("acc", 0) != 0:
		mods.append([s.get("label", s.name), int(s.acc)])
	if s.has("item"):
		mods.append(["Easy to throw", 4])
	if t.status.has("marked"):
		mods.append(["Marked", 3])
	if t.status.has("corroded"):
		mods.append(["Corroded", 2])
	if t.status.has("broken"):
		mods.append(["Shield broken", 3])
	if t.row == "back" and s.get("reach", "") == "ranged":
		mods.append(["Back row", -2])
	var bonus := Rules.sum(mods)
	return {"mods": mods, "target": t.def, "chance": 100 if s.get("sure", false) else Rules.chance(bonus, t.def), "sure": s.get("sure", false), "dice": s.get("dice", ""), "flat": _flat(u, s), "type": s.get("type", ""), "weak": t.weak.has(s.get("type", ""))}


func _flat(u: Dictionary, s: Dictionary) -> int:
	if s.has("item"):
		return int(s.get("bonus", 0))
	return int(u.damage) + (int(u.attrs[s.attr]) if u.side == 0 and s.has("attr") else 0)


func act(id: String, target: Dictionary) -> Array:
	var u := active
	var s := definition(id, u)
	var ev := []
	if s.get("showstopper", false):
		spotlight = 0
		tally.shows += 1
	else:
		u.ap -= int(s.get("cost", 0))
		u.spent = int(u.get("spent", 0)) + int(s.get("cost", 0))
	u.uses[id] = int(u.uses.get(id, 0)) + 1
	if u.side == 0:
		tally.skills[id] = int(tally.skills.get(id, 0)) + 1
	var type: String = s.get("type", "")
	if type == "random":
		type = TYPES[rng.randi() % TYPES.size()]
	var list := [target]
	if s.target in ["enemies", "allies"]:
		list = targets(u, id)
	ev.append({"t": "act", "unit": u, "skill": s, "id": id, "targets": list, "type": type})
	match s.kind:
		"attack":
			for t in list:
				_attack(ev, u, s, t, type)
			if list.size() > 0 and u.side == 0:
				_advance_cue(ev, type, ev.any(func(e): return e.t == "damage" and e.unit.side == 1))
		"heal", "revive":
			for t in list:
				if t.hp <= 0 and s.kind == "heal" and not s.get("revives", false):
					continue
				var r := Rules.roll(s.dice, rng)
				var n: int = r.total + int(s.get("bonus", 0)) + (int(u.attrs[s.attr]) if s.has("attr") else 0)
				if t.hp <= 0:
					t.time = 30.0
					t.status = {}
					ev.append({"t": "revive", "unit": t})
				n = mini(n, t.max - t.hp)
				t.hp += n
				ev.append({"t": "heal", "unit": t, "amount": n, "roll": r})
				_apply_status(ev, s, t)
		"buff", "debuff":
			for t in list:
				if s.has("delay"):
					t.time += float(s.delay)
					ev.append({"t": "delay", "unit": t})
				_apply_status(ev, s, t)
		"move":
			u.row = "back" if u.row == "front" else "front"
			ev.append({"t": "move", "unit": u})
		"reshield":
			target.shield = target.shield_max
			ev.append({"t": "reshield", "unit": target})
		"summon":
			for i in int(s.count):
				if alive(1).size() < 4:
					var n := _add_enemy(s.summon)
					n.time = 30.0 + i * 12
					ev.append({"t": "summon", "unit": n})
	if s.get("ends", false):
		u.ap = 0
	return ev


func _apply_status(ev: Array, s: Dictionary, t: Dictionary) -> void:
	for k in s.get("status", {}):
		if t.hp <= 0:
			continue
		t.status[k] = maxi(int(t.status.get(k, 0)), int(s.status[k]))
		if k == "haste":
			t.time *= 0.25
		ev.append({"t": "status", "unit": t, "status": k})


func _attack(ev: Array, u: Dictionary, s: Dictionary, t: Dictionary, type: String) -> void:
	if t.hp <= 0:
		return
	var p := preview(u, s.id, t)
	var die := rng.randi_range(1, 20)
	var total: int = die + Rules.sum(p.mods)
	var crit := die == 20
	var hit: bool = p.sure or crit or (die != 1 and total >= t.def)
	ev.append({"t": "roll", "unit": u, "target": t, "die": die, "mods": p.mods, "total": total, "need": t.def, "hit": hit, "crit": crit, "fumble": die == 1 and not p.sure, "sure": p.sure})
	if not hit:
		if die == 1 and u.side == 0:
			u.time += 5.0
		return
	var r := Rules.roll(s.dice, rng)
	var n: int = r.total + p.flat
	var notes := []
	if crit:
		n += r.total
		notes.append("critical, dice doubled")
		if u.side == 0:
			tally.crits += 1
			_light(10)
	if t.status.has("broken"):
		n = int(n * 1.5)
		notes.append("shield broken, x1.5")
	elif t.shield > 0:
		n = int(ceil(n * 0.6))
		notes.append("shielded, x0.6")
	if u.status.has("weak"):
		n = int(ceil(n * 0.5))
		notes.append("weakened, x0.5")
	if t.status.has("guard"):
		n = int(ceil(n * 0.5))
		notes.append("in cover, x0.5")
	if story and u.side == 1:
		n = int(ceil(n * 0.7))
	n = maxi(n, 1)
	ev.append({"t": "damage_roll", "roll": r, "flat": p.flat, "notes": notes, "total": n, "type": type})
	_shield_hit(ev, t, type, int(s.get("shield", 0)))
	_hurt(ev, t, n, type, s.get("name", ""), crit)
	if u.side == 0:
		_light(6)
		tally.types[type] = int(tally.types.get(type, 0)) + 1
	else:
		tally.taken += n
		_light(4)
		if s.has("drain"):
			spotlight = maxi(0, spotlight - int(s.drain))
			ev.append({"t": "drain"})
	if t.hp > 0:
		if s.has("delay"):
			t.time += float(s.delay)
			ev.append({"t": "delay", "unit": t})
		_apply_status(ev, s, t)
	# The scenery joins in: wet ground carries arc, and old gas lines love heat.
	if u.side == 0 and type == "arc" and stage == "moor" and s.target == "enemy":
		var others := alive(1).filter(func(x): return x != t)
		if not others.is_empty():
			ev.append({"t": "note", "text": "The wet ground carries the charge!"})
			_hurt(ev, others[0], rng.randi_range(1, 6), "arc", "Wet ground")
	if type == "heat" and stage == "hold" and t.hp > 0 and rng.randf() < 0.4:
		ev.append({"t": "note", "text": "A gas line catches!"})
		_hurt(ev, t, rng.randi_range(2, 8), "heat", "Gas line")


func _shield_hit(ev: Array, t: Dictionary, type: String, power: int) -> void:
	if t.shield <= 0 or power <= 0 or not t.weak.has(type):
		return
	t.shield = maxi(0, t.shield - power)
	ev.append({"t": "shield", "unit": t})
	if t.shield == 0:
		t.status["broken"] = 9
		t.time += 25.0
		tally.breaks += 1
		_light(12)
		ev.append({"t": "break", "unit": t})


func _hurt(ev: Array, t: Dictionary, n: int, type: String, source: String, crit := false) -> void:
	if t.hp <= 0:
		return
	t.hp = maxi(0, t.hp - n)
	ev.append({"t": "damage", "unit": t, "amount": n, "type": type, "source": source, "crit": crit, "hp": t.hp})
	if t.hp == 0:
		if t.side == 0:
			tally.downs += 1
		ev.append({"t": "ko", "unit": t})
	elif not t.get("phase", {}).is_empty() and t.hp <= t.max * float(t.phase.at):
		var ph: Dictionary = t.phase
		t.phase = {}
		t.weak = ph.weak.duplicate()
		t.shield_max = int(ph.shield)
		t.shield = t.shield_max
		t.status.erase("broken")
		t.next_skill = ph.skill
		t.time = minf(t.time, 5.0)
		ev.append({"t": "phase", "unit": t, "line": ph.line})


func _light(n: int) -> void:
	spotlight = clampi(spotlight + n, 0, 100)


func _new_cue() -> void:
	var have := {}
	for u in alive(0):
		for id in u.skills:
			var d := definition(id, u)
			if d.kind == "attack" and d.get("type", "random") != "random":
				have[d.type] = true
	var k := have.keys()
	if k.is_empty():
		k = ["kinetic"]
	var a: String = k[rng.randi() % k.size()]
	var b: String = k[rng.randi() % k.size()]
	for i in 6:
		if b == a:
			b = k[rng.randi() % k.size()]
	cue = [a, b]
	cue_step = 0


func _advance_cue(ev: Array, type: String, landed: bool) -> void:
	if not landed:
		return
	if type == cue[cue_step]:
		cue_step += 1
		ev.append({"t": "cue", "done": cue_step >= cue.size()})
		if cue_step >= cue.size():
			tally.cues += 1
			_light(35)
			_new_cue()
	elif cue_step > 0 and type == cue[0]:
		cue_step = 1


## Picks an action for whoever is active. Used by enemies, and by tests to play both sides.
func choose() -> Dictionary:
	var u := active
	var best := {}
	var score := -1e9
	if u.has("next_skill"):
		var id: String = u.next_skill
		u.erase("next_skill")
		return {"id": id, "target": u}
	var ids: Array = u.skills.duplicate()
	if u.side == 0:
		ids.append(u.show)
		if u.row == "back" and u.skills.any(func(i): return definition(i, u).get("reach", "") == "melee"):
			ids.append("shift")
	for id in ids:
		if blocked(u, id) != "":
			continue
		var s := definition(id, u)
		for t in targets(u, id):
			var v := 0.0
			match s.kind:
				"attack":
					var p := preview(u, id, t)
					v = (Rules.average(s.dice) + p.flat) * p.chance / 100.0
					if t.weak.has(s.type) and t.shield > 0:
						v += 4.0 * int(s.get("shield", 0))
					if s.target == "enemies":
						v *= 0.75 * targets(u, id).size()
					if t.hp <= v:
						v += 5
					v /= maxf(1.0, s.get("cost", 2) / 2.0)
					if s.get("showstopper", false):
						v += 20
					if u.side == 1:
						v = float(s.get("weight", 1)) * rng.randf_range(2.0, 6.0) + (2.0 if t.row == "front" else 0.0) + rng.randf() * 3.0
				"heal":
					v = (t.max - t.hp) * 0.55 if t.hp < t.max * 0.5 else -5.0
				"revive":
					v = 30.0
				"reshield":
					v = 7.0 if t.shield == 0 and not t.status.has("broken") else -5.0
				"buff":
					v = 6.0 if not t.status.has(s.status.keys()[0]) else -5.0
				"debuff":
					v = 5.0 if not t.status.has(s.status.keys()[0]) else -5.0
				"move":
					v = 9.0
			if v > score:
				score = v
				best = {"id": id, "target": t}
	if score <= 0:
		return {}
	return best


## Ottoline's review, from one to five stars.
func review() -> Dictionary:
	var pts := 1.0
	pts += minf(tally.types.size(), 4) * 0.25
	pts += minf(tally.skills.size(), 8) * 0.1
	pts += minf(tally.cues, 2) * 0.55
	pts += minf(tally.breaks, 3) * 0.2
	pts += 0.5 if tally.shows > 0 else 0.0
	pts -= tally.downs * 0.6
	pts -= 0.4 if tally.turns > 16 else 0.0
	return {"stars": clampi(int(round(pts)), 1, 5), "tally": tally}
