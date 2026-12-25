class_name Space
extends Node2D
## Flying around the system, and the view from orbit with its scanning, mining and landing.

const DOCK := 92.0
var main: Main
var system: Dictionary = Content.data.system.halfpenny
var orbiting := ""
var frozen := true
var pos := Vector2(0, 330)
var vel := Vector2.ZERO
var dir := Vector2(0, -1)
var cam := Vector2.ZERO
var tender := Tender.new()
var stars := []
var dust := []
var sprites := {}          # planet id -> ColorRect
var ship_sprite := Sprite2D.new()
var sun := ColorRect.new()
var prompt: PanelContainer
var prompt_label := UI.label("", 17, UI.TEXT, UI.BOLD)
var layer := CanvasLayer.new()
var orbit: OrbitView
var auto_dir := Vector2.ZERO
var _t := 0.0


func _init(m: Main, planet: String) -> void:
	main = m
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 260:
		stars.append([Vector2(rng.randf() * 1400, rng.randf() * 840), rng.randf_range(0.04, 0.3), [Color("cfe0ff"), Color("ffe6c0"), Color("ffffff"), Color("b8a0ff")][rng.randi() % 4], rng.randf() * TAU])
	add_child(tender)
	for id in system.planets:
		var p: Dictionary = Content.data.planets[id]
		var r := planet_rect(id, float(p.size) * 2.2 * 1.12, 72.0)
		sprites[id] = r
		add_child(r)
	sun.size = Vector2(300, 300)
	sun.material = _sun_material()
	add_child(sun)
	ship_sprite.texture = tender.get_texture()
	ship_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ship_sprite.scale = Vector2(1.5, 1.5)
	add_child(ship_sprite)
	add_child(layer)
	prompt = UI.panel(prompt_label)
	prompt.add_theme_stylebox_override("panel", UI.box(Color("0d1122e8"), UI.GOLD, 1, 5, 6))
	prompt.theme = UI.theme()
	prompt.visible = false
	layer.add_child(prompt)
	var tip := UI.label("WASD or arrows to fly      E to orbit      Q to leave the helm", 16, UI.DIM)
	tip.position = Vector2(420, 690)
	layer.add_child(tip)
	if planet != "":
		var at: Array = Content.data.planets[planet].pos
		pos = Vector2(at[0], at[1]) + Vector2(0, 70)
	cam = pos
	if planet != "": _enter.call_deferred(planet)


static func planet_rect(id: String, px: float, res: float) -> ColorRect:
	var p: Dictionary = Content.data.planets[id]
	var r := ColorRect.new()
	r.size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/planet.gdshader")
	for i in 4: m.set_shader_parameter("c%d" % i, Color(p.colors[i]))
	m.set_shader_parameter("atmos", Color(p.atmos))
	m.set_shader_parameter("clouds", float(p.clouds))
	m.set_shader_parameter("seed", float(p.seed))
	m.set_shader_parameter("banding", float(p.banding))
	m.set_shader_parameter("px", res)
	r.material = m
	return r


func _sun_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sun.gdshader")
	m.set_shader_parameter("tint", Color(system.star))
	return m


func _unhandled_input(e: InputEvent) -> void:
	if frozen or main.busy or main.screen or orbit:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_Q:
		get_viewport().set_input_as_handled()
		leave()
	elif e.is_action_pressed("ui_accept") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E):
		var id := _near()
		if id != "":
			get_viewport().set_input_as_handled()
			_enter(id)


func leave() -> void:
	if frozen: return
	frozen = true
	main.go_world("understudy", "helm")


## Esc closes the innermost view. Returns false when there is nothing left to close.
func back() -> bool:
	if orbit:
		orbit.back()
		return true
	return false


func _near() -> String:
	for id in system.planets:
		var p: Dictionary = Content.data.planets[id]
		if pos.distance_to(Vector2(p.pos[0], p.pos[1])) < DOCK: return id
	return ""


func _enter(id: String) -> void:
	orbiting = id
	vel = Vector2.ZERO
	Sfx.play("airlock", 1.2, 0.6)
	if not Game.s.planets.has(id): Game.s.planets[id] = {"bands": {}, "sites": [], "scanned": false, "digs": 0}
	orbit = OrbitView.new(self, id)
	layer.add_child(orbit)
	orbit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func leave_orbit() -> void:
	orbit.queue_free()
	orbit = null
	orbiting = ""
	main.autosave()


func _process(delta: float) -> void:
	_t += delta
	var push := Vector2.ZERO
	if not frozen and orbit == null:
		push = auto_dir if auto_dir != Vector2.ZERO else Input.get_vector("left", "right", "up", "down")
	if push.length() > 0.1:
		dir = dir.slerp(push.normalized(), minf(1, delta * 6)).normalized()
		vel += push * 420 * delta
	vel = vel.limit_length(250) * exp(-delta * (0.9 if push.length() > 0.1 else 2.2))
	pos += vel * delta
	pos = pos.limit_length(980)
	tender.thrust = lerpf(tender.thrust, push.length(), minf(1, delta * 8))
	tender.heading(dir, clampf(dir.cross(vel.normalized()) * 0.5, -0.5, 0.5))
	cam = cam.lerp(pos + vel * 0.25, 1 - exp(-delta * 4))
	var mid := Vector2(640, 360) - cam
	for id in sprites:
		var p: Dictionary = Content.data.planets[id]
		var r: ColorRect = sprites[id]
		r.position = (Vector2(p.pos[0], p.pos[1]) + mid - r.size / 2).round()
		r.material.set_shader_parameter("sun", (-Vector2(p.pos[0], p.pos[1])).normalized())
	sun.position = (mid - sun.size / 2).round()
	ship_sprite.position = (pos + mid).round()
	if push.length() > 0.1 or vel.length() > 40:
		dust.append([pos - dir * 34 + Vector2(randf_range(-6, 6), randf_range(-6, 6)), 1.0])
	for d in dust: d[1] -= delta * 1.3
	dust = dust.filter(func(d): return d[1] > 0)
	var near := _near() if not frozen and orbit == null else ""
	prompt.visible = near != ""
	if near != "":
		prompt_label.text = "E   Orbit " + str(Content.data.planets[near].name)
		prompt.reset_size()
		prompt.position = pos + mid + Vector2(-prompt.size.x / 2, 60)
	visible = orbit == null
	queue_redraw()


func _draw() -> void:
	var mid := Vector2(640, 360) - cam
	draw_rect(Rect2(0, 0, 1280, 720), Color("060814"))
	# Far-off tide currents, slow ribbons of light.
	for k in 3:
		var pts := PackedVector2Array()
		for i in 40:
			var x := i * 34.0 - 20
			pts.append(Vector2(x, 150 + k * 210 + sin(x * 0.004 + k * 2 + _t * 0.08) * 90 - cam.y * 0.08 - cam.x * 0.02))
		for w in 4: draw_polyline(pts, Color([Color("3a5fbf"), Color("7a4fbf"), Color("2f8f9f")][k], 0.035), 150.0 - w * 34)
	for s in stars:
		var p: Vector2 = s[0] - cam * s[1]
		p = Vector2(fposmod(p.x, 1400) - 60, fposmod(p.y, 840) - 60).round()
		var b := 0.55 + 0.45 * sin(_t * 1.4 + s[3])
		var z := 3 if s[1] > 0.24 else 2
		draw_rect(Rect2(p, Vector2(z, z)), Color(s[2], b * (0.4 + s[1] * 2)))
	for id in system.planets:
		var p: Dictionary = Content.data.planets[id]
		var at := Vector2(p.pos[0], p.pos[1])
		draw_arc(mid, at.length(), 0, TAU, 160, Color("5f78b0", 0.22), 2)
		var known: bool = Game.s.planets.has(id) and Game.s.planets[id].scanned
		var name_at := at + mid + Vector2(0, float(p.size) * 1.3 + 26)
		draw_string(UI.BOLD, name_at - Vector2(100, 0), p.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 18, UI.TEXT)
		draw_string(UI.BODY, name_at + Vector2(-100, 18), "Scanned" if known else "Unsurveyed", HORIZONTAL_ALIGNMENT_CENTER, 200, 14, UI.GOOD if known else UI.DIM)
		# An arrow at the edge of the screen for planets out of view.
		var sp := at + mid
		if not Rect2(30, 30, 1220, 660).has_point(sp):
			var a := (sp - Vector2(640, 360)).normalized()
			var e := Vector2(640, 360) + a * minf(580 / maxf(absf(a.x), 0.01), 300 / maxf(absf(a.y), 0.01))
			var c := Color(p.atmos)
			draw_colored_polygon(PackedVector2Array([e + a * 14, e + a.orthogonal() * 9 - a * 5, e - a.orthogonal() * 9 - a * 5]), c)
			draw_string(UI.BODY, e - a * 30 - Vector2(60, -5), p.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, c)
	for d in dust:
		draw_rect(Rect2((d[0] + mid).round(), Vector2(3, 3)), Color(0.6, 0.85, 1.0, d[1] * 0.5))
