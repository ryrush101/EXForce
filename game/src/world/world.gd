class_name World
extends Node2D
## A walkable map: the hero, the party trailing behind, people to talk to, and trouble on patrol.

const ZOOM := 2.0
const VIEW := Vector2(640, 360)
const WALK := 118.0
const SIGHT := 132.0
var main: Node
var map_id: String
var map: Dictionary
var ground: Ground
var sorted := Node2D.new()
var over := Node2D.new()          # glows, drawn on top
var cam := Camera2D.new()
var hero: Actor
var followers: Array[Actor] = []
var trail := PackedVector2Array()
var things: Array[Thing] = []
var blocked := {}
var lightmap: LightMap
var frozen := true
var focus: Thing = null
var prompt: PanelContainer
var prompt_label := UI.label("", 17, UI.TEXT, UI.BOLD)
var mist: ShaderMaterial
var overlay := CanvasLayer.new()
var _t := 0.0
var _step := 0.0
var _dirty := false
var _motes := []
var _tune := []
var grace := 0.0                  # seconds during which enemies ignore you
var auto_dir := Vector2.ZERO      # used by tests to steer


func _init(m: Node, id: String, start: Variant) -> void:
	main = m
	map_id = id
	map = Content.maps[id]
	ground = Ground.new(map.rows, map.theme)
	add_child(ground)
	sorted.y_sort_enabled = true
	add_child(sorted)
	add_child(over)
	hero = Actor.new(main.hero_sheet)
	var s: Array = map.spawns.get(start, map.spawns.values()[0]) if start is String else start
	hero.position = Vector2(float(s[0]) + 0.5, float(s[1]) + 0.5) * 32 if start is String else Vector2(s[0], s[1])
	hero.reflect = map.theme != "moor"
	hero.facing = 0
	sorted.add_child(hero)
	cam.zoom = Vector2(ZOOM, ZOOM)
	add_child(cam)
	_make_overlay()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	over.material = mat
	over.draw.connect(_draw_glow)
	for i in 46:
		_motes.append([Vector2(randf() * VIEW.x, randf() * VIEW.y), randf() * TAU, randf_range(0.4, 1.2)])
	_spawn()
	_spawn_party()
	Game.changed.connect(func(): _dirty = true)


func _ready() -> void:
	cam.make_current()
	_follow(1.0)
	Sfx.play_music(map.music)


func _make_overlay() -> void:
	overlay.layer = 1
	add_child(overlay)
	lightmap = LightMap.new(Color(map.ambient))
	add_child(lightmap)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/lightmap.gdshader")
	sm.set_shader_parameter("lights", lightmap.get_texture())
	r.material = sm
	overlay.add_child(r)
	if map.has("fog"):
		var f := ColorRect.new()
		f.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mist = ShaderMaterial.new()
		mist.shader = preload("res://shaders/mist.gdshader")
		var n := FastNoiseLite.new()
		n.frequency = 0.014
		n.fractal_octaves = 4
		var tex := NoiseTexture2D.new()
		tex.seamless = true
		tex.noise = n
		tex.width = 256
		tex.height = 256
		mist.set_shader_parameter("noise", tex)
		mist.set_shader_parameter("amount", float(map.fog))
		f.material = mist
		overlay.add_child(f)
	prompt = UI.panel(prompt_label, Color("0d1122e8"), UI.GOLD)
	prompt.add_theme_stylebox_override("panel", UI.box(Color("0d1122e8"), UI.GOLD, 1, 5, 6))
	prompt.visible = false
	prompt.theme = UI.theme()
	overlay.add_child(prompt)


# ---- Building the map's contents

func _present(d: Dictionary) -> bool:
	if not Game.test(d.get("if")):
		return false
	if d.type == "enemy" and Game.flag(d.id + "_won"):
		return false
	# Once the boarding starts, the crew walks with you instead of standing at their posts.
	return not (d.type == "npc" and crew_walks() and Game.s.party.has(d.get("id", "")))


func crew_walks() -> bool:
	return map.theme != "ship" or (Game.flag("boarded") and not Game.flag("won"))


func _spawn() -> void:
	var have := {}
	for t in things.duplicate():
		if _present(t.def):
			have[t.def] = true
			if t.kind == "chest":
				t.sprite = "chest_open" if Game.flag("chest_" + t.def.id) else "chest"
				t.queue_redraw()
		else:
			things.erase(t)
			t.queue_free()
			if focus == t: focus = null
	for d in map.entities:
		if not have.has(d) and _present(d):
			var t := Thing.new(d)
			things.append(t)
			sorted.add_child(t)
	blocked.clear()
	for t in things:
		for c in t.cells:
			blocked[c] = true


func _spawn_party() -> void:
	var want := []
	if crew_walks():
		for id in Game.s.party:
			if id != "hero": want.append(id)
	if followers.size() == want.size():
		return
	for f in followers: f.queue_free()
	followers.clear()
	trail = PackedVector2Array([hero.position])
	for id in want:
		var a := Actor.new(load("res://art/ch_%s.png" % id))
		a.position = hero.position
		a.reflect = hero.reflect
		sorted.add_child(a)
		followers.append(a)


# ---- Moving about

func open_at(p: Vector2, r := 8.0) -> bool:
	for o in [Vector2(-r, -5), Vector2(r, -5), Vector2(-r, 4), Vector2(r, 4)]:
		var c := Vector2i(((p + o) / 32.0).floor())
		if not ground.is_open(c.x, c.y) or blocked.has(c):
			return false
	return true


func slide(p: Vector2, v: Vector2, r := 8.0) -> Vector2:
	if open_at(p + v, r): return p + v
	if open_at(p + Vector2(v.x, 0), r): p.x += v.x
	elif open_at(p + Vector2(0, v.y), r): p.y += v.y
	return p


func _process(delta: float) -> void:
	_t += delta
	grace = maxf(0, grace - delta)
	if _dirty:
		_dirty = false
		_spawn()
		_spawn_party()
	var dir := Vector2.ZERO
	if not frozen:
		dir = auto_dir if auto_dir != Vector2.ZERO else Input.get_vector("left", "right", "up", "down")
	hero.moving = false
	if dir.length() > 0.1:
		var before := hero.position
		hero.position = slide(hero.position, dir.limit_length(1.0) * WALK * delta)
		hero.face(dir)
		hero.speed = before.distance_to(hero.position) / maxf(delta, 0.001)
		hero.moving = hero.speed > 12
		_step += before.distance_to(hero.position)
		if _step > 40:
			_step = 0
			Sfx.play("step", randf_range(0.85, 1.15), 0.3 if map.theme != "moor" else 0.18)
	_walk_followers(delta)
	if not frozen:
		_run_enemies(delta)
		_find_focus()
		_check_exits()
	else:
		for t in things:
			if t.kind == "enemy": t.actor.moving = false
		prompt.visible = false
	for t in things:
		if t.kind == "npc" and t.position.distance_to(hero.position) < 76:
			t.actor.face(hero.position - t.position)
	_follow(1.0 - exp(-delta * 7.0))
	_lights()
	over.queue_redraw()


func _walk_followers(delta: float) -> void:
	if followers.is_empty():
		return
	if trail.is_empty() or trail[-1].distance_to(hero.position) > 3:
		trail.append(hero.position)
		if trail.size() > 90: trail.remove_at(0)
	for i in followers.size():
		var f := followers[i]
		var goal := trail[maxi(0, trail.size() - 1 - (i + 1) * 10)]
		var gap := goal - f.position
		f.moving = gap.length() > 3
		if f.moving:
			f.speed = WALK
			f.face(gap)
			f.position += gap.limit_length(WALK * 1.25 * delta)


func _follow(k: float) -> void:
	var goal := hero.position + Vector2(0, -20)
	cam.position = cam.position.lerp(goal, k) if k < 1.0 else goal
	cam.offset = cam.position.snapped(Vector2(0.5, 0.5)) - cam.position


func _check_exits() -> void:
	for t in things:
		if t.kind == "exit" and t.position.distance_to(hero.position) < 24:
			frozen = true
			Sfx.play("door")
			main.go_world(t.def.map, t.def.spawn)
			return


# ---- Trouble

func _clear_view(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 14) + 1
	for i in n + 1:
		var p := a.lerp(b, i / float(n)) / 32.0
		if not ground.is_floor(int(floor(p.x)), int(floor(p.y))): return false
	return true


func _run_enemies(delta: float) -> void:
	for t in things:
		if t.kind == "boss" and grace <= 0 and t.position.distance_to(hero.position) < 74:
			interact(t)
			return
		if t.kind != "enemy":
			continue
		var d := t.position.distance_to(hero.position)
		var sees := grace <= 0 and d < (SIGHT if t.mode == "patrol" else SIGHT * 1.7) and _clear_view(t.position, hero.position)
		if t.mode == "patrol" and sees:
			t.mode = "chase"
			t.pause = 0.45
			t.actor.alert = 0.9
			Sfx.play("alarm" if t.sprite != "drone" else "blip", 1.4, 0.4)
		elif t.mode == "chase" and not sees and grace > 0:
			t.mode = "patrol"
		elif t.mode == "chase" and d > SIGHT * 1.9:
			t.mode = "patrol"
		if t.mode == "chase" and d < 25:
			_start_fight(t, false)
			return
		if t.pause > 0:
			t.pause -= delta
			t.actor.moving = false
			continue
		var goal: Vector2 = hero.position if t.mode == "chase" else t.path[t.leg]
		var gap := goal - t.position
		var sp := 84.0 if t.mode == "chase" else 42.0
		if gap.length() < 4 and t.mode == "patrol":
			t.leg = (t.leg + 1) % t.path.size()
			t.pause = randf_range(0.6, 1.6)
			continue
		var was := t.position
		t.position = slide(t.position, gap.limit_length(sp * delta), 7)
		if was.distance_to(t.position) < 0.05 and t.mode == "patrol":
			t.leg = (t.leg + 1) % t.path.size()
		t.actor.moving = true
		t.actor.speed = sp
		t.actor.face(gap)


func _start_fight(t: Thing, first: bool) -> void:
	frozen = true
	hero.moving = false
	var won: bool = await main.fight(t.def.encounter, first)
	if won:
		Game.set_flag(t.def.id + "_won")
		main.autosave()
	else:
		t.position = t.home
		t.mode = "patrol"
	grace = 1.6
	frozen = main.busy


# ---- Talking and touching

func _find_focus() -> void:
	var best: Thing = null
	var gap := 1e9
	for t in things:
		if not (t.def.has("talk") or t.kind in ["chest", "chime", "enemy"]):
			continue
		if t.kind == "chest" and Game.flag("chest_" + t.def.id):
			continue
		if t.kind == "chime" and Game.flag("tune_open"):
			continue
		var reach := 46.0 + (int(t.def.get("w", 1)) - 1) * 12.0
		if t.kind == "enemy": reach = 58
		if t.kind == "zone": reach = 90
		if t.kind == "gate" and t.def.has("h"): reach = 66
		var to := t.position - hero.position
		if t.def.get("wall", false): to.y += 20
		var d := to.length()
		if d < reach and d < gap:
			gap = d
			best = t
	focus = best
	prompt.visible = best != null
	if best:
		var verb := "Strike first" if best.kind == "enemy" else str(best.def.get("label", "Look"))
		if prompt_label.text != "E   " + verb:
			prompt_label.text = "E   " + verb
			prompt.reset_size()
		var top := best.position + Vector2(0, -74 if best.actor else -58)
		if best.kind == "boss": top.y -= 60
		prompt.position = ((top - _top_left()) * ZOOM - Vector2(prompt.size.x / 2, prompt.size.y)).round().clamp(Vector2(8, 8), Vector2(1272, 640) - prompt.size)


func _top_left() -> Vector2: return cam.position + cam.offset - VIEW / 2


func _unhandled_input(e: InputEvent) -> void:
	if frozen or main.busy or focus == null:
		return
	if e.is_action_pressed("ui_accept") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		interact(focus)


func interact(t: Thing) -> void:
	if _dirty or not things.has(t):
		return      # the map is about to change under us
	hero.face(t.position - hero.position)
	var boss := t.kind == "boss"
	match t.kind:
		"enemy":
			Sfx.play("swing")
			_start_fight(t, true)
			return
		"chest":
			Sfx.play("pickup")
			Game.set_flag("chest_" + t.def.id)
			for i in t.def["items"]: Game.give(i[0], int(i[1]))
			return
		"chime":
			_ring(t)
			return
	for row in t.def.talk:
		if row[0] == "" or Game.test(row[0]):
			await main.talk(row[1])      # t may be gone by the time this returns
			if boss: grace = 1.5
			return


func _ring(t: Thing) -> void:
	Sfx.play(t.def.id)
	t.modulate = Color(1.7, 1.7, 1.7)
	create_tween().tween_property(t, "modulate", Color.WHITE, 0.7)
	_tune.append(t.def.id)
	_tune = _tune.slice(-3)
	if _tune == ["low", "high", "mid"]:
		frozen = true
		await get_tree().create_timer(0.8).timeout
		Sfx.play("secret")
		await main.talk("tune_solved")


## Runs the map's arrival scene, if it has one waiting.
func arrive() -> void:
	for row in map.on_enter:
		if Game.test(row[0]):
			if map.has("seen"): Game.set_flag(map.seen)
			await main.talk(row[1])
			return


# ---- Light and air

func _lights() -> void:
	var tl := _top_left()
	var list := [[hero.position + Vector2(0, -16), Color("ffe6c0"), 120.0, 0.5]]
	for t in things:
		if t.light.a > 0:
			var f := 1.0 + 0.06 * sin(_t * 3.1 + t.seed_t) + (0.09 * sin(_t * 17 + t.seed_t) if t.sprite in ["forge", "oven", "lamp"] else 0.0)
			var big := 210.0 if t.kind in ["boss", "gate"] or t.sprite in ["tide", "helm", "pod"] else 128.0
			list.append([t.position + Vector2(0, -22), t.light, big * f, 0.85])
		if t.kind == "enemy":
			list.append([t.position + Vector2(0, -14), Color("ff8a5a") if t.mode == "chase" else Color("ffb070"), 74.0, 0.6])
	lightmap.refresh(tl, list)
	if mist: mist.set_shader_parameter("origin", tl)


func _draw_glow() -> void:
	var tl := _top_left()
	for t in things:
		if t.light.a > 0:
			var r := 44.0 if t.sprite != "tide" else 90.0
			var c := t.light
			over.draw_texture_rect(LightMap.blob(), Rect2(t.position + Vector2(-r, -r - 24), Vector2(r, r) * 2), false, Color(c.r, c.g, c.b, 0.16 + 0.03 * sin(_t * 2 + t.seed_t)))
	var tint := {"ship": Color("9fb8e0"), "moor": Color("a0ffd8"), "vault": Color("c8a0ff")}[map.theme] as Color
	for m in _motes:
		var p: Vector2 = m[0] + Vector2(sin(_t * 0.4 + m[1]) * 18, -_t * 7 * m[2]) - tl * 0.9
		p = Vector2(fposmod(p.x, VIEW.x), fposmod(p.y, VIEW.y))
		over.draw_rect(Rect2((p + tl).round(), Vector2(1, 1) * (2 if m[2] > 0.95 else 1)), Color(tint.r, tint.g, tint.b, 0.2 + 0.25 * sin(_t * 1.6 * m[2] + m[1])))
