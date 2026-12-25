extends Node
# Plays the whole game through its real screens, from New Game to the ending:
#   godot --headless --fixed-fps 30 -s ../tools/run.gd -- ../tests/playthrough.gd class seed
var main: Main
var world_id := ""
var route := []
var goal_key := ""
var stuck := 0.0
var frames := 0
var notes := {}
var fights := []
var losses := 0
var visited := {}
var failed := false
var last := ""


func _ready() -> void: _go.call_deferred()


func say(t: String) -> void:
	if t != last or t.begins_with("won vs") or t.begins_with("LOST"): print("[%5.1f min] %s" % [Game.s.playtime / 60.0, t])
	last = t


func fail(t: String) -> void:
	print("FAIL ", t)
	failed = true
	finish()


func finish() -> void:
	print("RESULT %s class=%s level=%d xp=%d stars=%s losses=%d minutes=%.1f log=%d items=%s mats=%s quests=%s" % ["FAIL" if failed else "OK", Game.hero().get("class"), Game.hero().get("level", 0), Game.s.xp, Game.s.stars, losses, Game.s.playtime / 60.0, Game.s.log.size(), Game.s["items"], Game.s.materials, Game.s.quests])
	get_tree().quit(1 if failed else 0)
	set_process(false)


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[2]))
	Game.rng.seed = int(a[2])
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	main.auto_battle = true
	await get_tree().create_timer(0.5).timeout
	await main.new_game()
	await get_tree().process_frame
	var c: CreateScreen = main.screen
	c.pick["class"] = a[1]
	for i in 3: c._next()
	await get_tree().create_timer(4.0).timeout
	for x in Rules.ATTRS:
		if c.rows[x].dice[0].value + c.rows[x].dice[1].value < 6: c._reroll(x)
		await get_tree().create_timer(1.0).timeout
	Game.s.dice = "instant"
	c._next()
	set_process(true)
	started = true
var started := false


func _find(type: Variant) -> Node:
	for n in main.root.get_children():
		if is_instance_of(n, type) and not n.is_queued_for_deletion(): return n
	return null


func _process(delta: float) -> void:
	if not started: return
	frames += 1
	if Game.s.playtime > 60 * 90: fail("took too long: " + last)
	stuck += delta
	if stuck > 240: fail("stuck: %s busy=%s frozen=%s" % [last, main.busy, main.world.frozen if main.world else "-"]); return
	if frames % 3000 == 0: print("  ..frame %d real %.0fs battle=%s turn=%s dialogue=%s busy=%s" % [frames, Time.get_ticks_msec() / 1000.0, main.battle != null, main.battle.model.turn if main.battle else 0, main.dialogue.active, main.busy])
	if frames % 3 != 0: return
	var d := main.dialogue
	if d.visible:
		if d.choices.get_child_count() > 0:
			_choose(d)
		else:
			d._skip = true
			if not d._typing: d.line_done.emit()
		stuck = 0
		return
	var res := _find(ResultScreen)
	if res:
		if not res.has_meta("seen"):
			res.set_meta("seen", true)
			say("won vs " + str(main.battle.encounter.enemies) + " HP " + str(Game.party().map(func(u): return "%d/%d" % [u.hp, Rules.stats(u).hp])))
			res.done.emit.call_deferred()
		stuck = 0
		return
	var lost := _find(DefeatScreen)
	if lost:
		if not lost.has_meta("seen"):
			lost.set_meta("seen", true)
			losses += 1
			say("LOST a fight at turn %d, foes %s" % [main.battle.model.turn, main.battle.model.alive(1).map(func(u): return "%s %d/%d" % [u.name, u.hp, u.max])])
			lost.done.emit.call_deferred("retry")
		return
	if main.battle:
		stuck = 0
		return
	if main.screen is EndingScreen:
		say("reached the ending")
		finish()
		return
	if main.screen is BuildScreen and not main.busy:
		if main.screen.process_mode == PROCESS_MODE_DISABLED: return
		for id in Content.data.rooms:
			var ok := true
			for m in Content.data.rooms[id].cost: ok = ok and int(Game.s.materials.get(m, 0)) >= int(Content.data.rooms[id].cost[m])
			if ok:
				say("building " + id)
				main.screen._build(id)
				return
		main.close()
		need_mats = true
		return
	if main.busy: return
	_level_up()
	if main.space: _space()
	elif main.world and not main.world.frozen: _walk(delta)
var need_mats := false


func _choose(d: DialogueBox) -> void:
	var list := d.choices.get_children()
	var pick: Button = null
	for b in list:
		if not visited.has(b.text):
			pick = b
			break
	if pick == null: pick = list[-1]
	if pick.text.begins_with("Return to the Understudy"): pick = list[-1]
	if pick.text.begins_with("Have Ottoline"): visited.erase(pick.text); pick = list[0]
	if pick.text.begins_with("Stay on Lull"): visited.erase(pick.text)
	visited[pick.text] = true
	pick.pressed.emit()


func _level_up() -> void:
	for u in Game.party():
		if u.points > 0:
			for id in Game.skill_tree(u):
				if Game.learn(u, id):
					say("%s learns %s" % [u.name, id])
					break
		for slot in ["armor", "gadget", "charm"]:
			for id in Game.s["items"].keys():
				var it: Dictionary = Content.item(id)
				if it.slot == slot and u.equip[slot] == "" and Game.can_equip(u, id): Game.equip(u, id); break
		if u.hp < Rules.stats(u).hp * 0.5 and Game.s["items"].has("patch_kit") and not Game.hero().is_empty():
			u.hp = mini(u.hp + 13, Rules.stats(u).hp); Game.take("patch_kit")


# ---- Space

func _enough() -> bool:
	var m: Dictionary = Game.s.materials
	return int(m.get("ferrite", 0)) >= 8 and (int(m.get("emberglass", 0)) >= 3 or int(m.get("coldsalt", 0)) >= 3)


func _space() -> void:
	var s := main.space
	if s.frozen: return
	if s.orbit == null:
		var want := ""
		for id in s.system.planets:
			if not Game.s.planets.has(id) or Game.s.planets[id].bands.size() < 3: want = id; break
		if want == "" and not _enough(): want = "scald" if randf() < 0.6 else "regret"
		if want == "" and not Game.flag("has_alloy"): want = "lull"
		if want == "":
			s.leave()
			return
		var p: Dictionary = Content.data.planets[want]
		var to := Vector2(p.pos[0], p.pos[1]) - s.pos
		say("flying to " + want)
		s.auto_dir = to.normalized() if to.length() > 60 else Vector2.ZERO
		if to.length() < 70: s.auto_dir = Vector2.ZERO; stuck = 0; s._enter(want)
		return
	var o := s.orbit
	if o.busy: return
	if o.scan:
		o.scan.value = clampf(o.scan.target + randf_range(-0.08, 0.08), 0, 1)
		o.scan.lock()
		return
	if o.dig:
		if o.dig.working: return
		if o.dig.wrecked or o.dig.depth >= int(o.dig.site.depth) or (o.dig.haul >= 6 and randf() < 0.4):
			say("mined %d %s%s" % [o.dig.haul, o.dig.site.give, " (wrecked)" if o.dig.wrecked else ""])
			o.dig._home()
		else: o.dig._dig(randf() < 0.3)
		stuck = 0
		return
	for b in OrbitView.BANDS:
		if not o.rec.bands.has(b):
			o._scan(b)
			stuck = 0
			return
	if not _enough():
		for sid in o.rec.sites:
			if Content.data.sites[sid].kind == "mine" and randf() < 0.6:
				o._mine(sid)
				return
	if o.id == "lull" and not Game.flag("has_alloy") and _enough():
		say("landing on Lull")
		o._land(Content.data.sites.land_lull)
		return
	s.leave_orbit()


# ---- Walking, with real pathfinding through the real map

func _next_goal() -> String:
	var w := main.world
	var on := func(k): return w.things.any(func(t): return t.key() == k)
	match w.map_id:
		"understudy":
			if Game.flag("boarded") and not Game.flag("won"): return "cargo_drones" if on.call("cargo_drones") else "boss"
			for k in ["ottoline", "bao", "wren", "idris", "prop_22_20"]:
				if not visited.has(k) and on.call(k): return k
			if Game.flag("has_alloy") and not Game.flag("studied"): return "wren"
			if Game.flag("studied") and not Game.flag("rooms_built") and _enough(): return "bay"
			return "prop_18_3"
		"lull_moor":
			if Game.flag("has_alloy"): return "prop_25_36"
			for k in ["prop_18_27", "moor_drones", "prop_6_9", "moor_chest", "moor_chest2", "moor_bailiff", "moor_squall"]:
				if on.call(k) and not visited.has(k): return k
			return "exit_23_4"
		"lull_vault":
			if not Game.flag("tune_open"):
				for k in ["vault_patrol", "vault_chest"]:
					if on.call(k) and not visited.has(k): return k
				if not Game.flag("box_open"): return "gate_30_14"
				if not visited.has("prop_34_12"): return "prop_34_12"
				return ["low", "high", "mid"][mini(w._tune.size(), 2)]
			for k in ["vault_guard", "core_chest"]:
				if on.call(k) and not visited.has(k): return k
			return "prop_19_4"
	return ""


func _walk(delta: float) -> void:
	var w := main.world
	var k := _next_goal()
	var t: Thing = null
	for x in w.things: if x.key() == k: t = x
	if t == null: fail("no such thing on the map: " + k); return
	if k != goal_key:
		goal_key = k
		stuck = 0
		say("%s: heading for %s" % [w.map_id, t.def.get("label", k)])
	if w.focus == t and w.hero.position.distance_to(t.position) < 60:
		w.auto_dir = Vector2.ZERO
		visited[k] = true
		w.interact(t)
		return
	var path := _path(w, t)
	if path.is_empty(): fail("no path to %s from %s" % [k, w.hero.position / 32]); return
	var at := w.hero.position
	var next: Vector2 = path[0] if path.size() == 1 else path[1]
	if path.size() == 1: next = t.position
	w.auto_dir = (next - at).normalized()


func _path(w: World, t: Thing) -> Array:
	var start := Vector2i((w.hero.position / 32).floor())
	var prev := {start: start}
	var q := [start]
	var best := start
	var gap := 1e9
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		var d := (Vector2(c) * 32 + Vector2(16, 16)).distance_to(t.position)
		if d < gap: gap = d; best = c
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x: Vector2i = c + n
			if not prev.has(x) and w.ground.is_open(x.x, x.y) and not w.blocked.has(x):
				prev[x] = c
				q.append(x)
	if gap > 80: return []
	var out := []
	var c := best
	while c != start:
		out.push_front(Vector2(c) * 32 + Vector2(16, 18))
		c = prev[c]
	out.push_front(Vector2(start) * 32 + Vector2(16, 18))
	return out
