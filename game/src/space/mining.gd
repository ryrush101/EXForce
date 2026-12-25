class_name MiningView
extends Control
## Push your luck with a drilling drone. Every layer is richer and riskier, and you can stop whenever you like.

const CELL := 8
var orbit: OrbitView
var sid: String
var site: Dictionary
var planet: Dictionary
var depth := 0
var haul := 0
var side := UI.vbox(10)
var canvas := Control.new()
var drone_y := 0.0
var shake := 0.0
var wrecked := false
var working := false
var _t := 0.0
var chunks := []


func _init(o: OrbitView, site_id: String) -> void:
	orbit = o
	sid = site_id
	site = Content.data.sites[sid]
	planet = Content.data.planets[site.planet]
	mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_paint)
	add_child(canvas)
	var t := UI.title(site.name, 38)
	t.position = Vector2(40, 60)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", UI.INK)
	add_child(t)
	var p := UI.panel(side)
	p.position = Vector2(822, 250)
	p.custom_minimum_size = Vector2(430, 0)
	add_child(p)


func _ready() -> void:
	if Game.s.drones < 1:
		Game.s.drones = 3
		Game.s.credits = maxi(0, int(Game.s.credits) - 30)
		Game.toast.emit("Ottoline printed three more drones (30 credits)", UI.GOLD)
	_menu("")


func target(fast: bool) -> int:
	return int(site.hazard) + depth + (4 if fast else 0)


func per(fast: bool) -> int:
	return int(site.per) * (2 if fast else 1)


func _menu(line: String) -> void:
	working = false
	UI.clear(side)
	var m: Dictionary = Content.data.materials[site.give]
	side.add_child(UI.rich("[color=#%s][b]%s[/b][/color] in the hopper: [b]%d[/b]\n[color=#95a2c0]Layer %d of %d     Drones left %d     Aboard %d[/color]" % [Color(m.color).to_html(false), m.name, haul, depth, int(site.depth), int(Game.s.drones), int(Game.s.materials.get(site.give, 0))], 18, 400))
	if line != "": side.add_child(UI.rich(line, 17, 400))
	var u := OrbitView.crew_best("grit")
	var bonus := Rules.sum(Game.check_mods(u, "grit"))
	var first: Button = null
	if depth < int(site.depth) and not wrecked:
		for fast in [false, true]:
			var b := UI.button("%s   +%d   (%d%%)" % ["Dig fast" if fast else "Dig carefully", per(fast), Rules.chance(bonus, target(fast))], _dig.bind(fast))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			side.add_child(b)
			if first == null: first = b
	var stop := UI.button("Bring it home" if haul > 0 and not wrecked else "Back to orbit", _home)
	stop.alignment = HORIZONTAL_ALIGNMENT_LEFT
	side.add_child(stop)
	if not wrecked: side.add_child(UI.label("%s: a failed roll wrecks the drone and half the haul." % site.danger, 14, UI.DIM))
	OrbitView.seat(side.get_parent())
	UI.focus(first if first else stop)


func _dig(fast: bool) -> void:
	if working: return
	working = true
	for b in side.get_children(): if b is Button: b.disabled = true
	Sfx.play("drill", 1.25 if fast else 1.0)
	shake = 0.5 if fast else 0.25
	create_tween().tween_property(self, "drone_y", float(depth + 1), 0.8)
	await get_tree().create_timer(0.7).timeout
	var u := OrbitView.crew_best("grit")
	var r := Rules.check(Game.check_mods(u, "grit"), target(fast), Game.rng)
	await orbit.space.main.show_check("%s drills layer %d" % [u.name, depth + 1], r)
	if r.success:
		depth += 1
		var n := per(fast) * (2 if r.crit else 1)
		haul += n
		Sfx.play("pickup")
		for i in 14: chunks.append([Vector2(400, _layer_y(depth) - 20), Vector2(randf_range(-160, 160), randf_range(-260, -80)), 1.0])
		_menu("[color=#8fe08a]+%d. %s[/color]" % [n, "A perfect seam! Double yield." if r.crit else ("That's the bottom of it." if depth >= int(site.depth) else "The next layer is richer in trouble.")])
	else:
		wrecked = true
		shake = 1.0
		haul = haul / 2
		Game.s.drones -= 1
		Sfx.play("boom")
		_menu("[color=#ff7a6a]%s! The drone is gone.[/color] You pull up half the haul on the emergency line." % site.danger)


func _home() -> void:
	if haul > 0:
		Game.give(site.give, haul)
		Sfx.play("pickup")
		if not Game.flag("mined_" + sid):
			Game.set_flag("mined_" + sid)
			orbit.space.main.announce(Game.add_xp(10))
	orbit.end_mine("A moment of silence for the drone. It was called Geoffrey." if wrecked else ("%d in the hold. I've labelled the crate RUBBLE, ARTISANAL." % haul if haul > 0 else "Nothing ventured, nothing drilled."))


func _layer_y(n: float) -> float: return 250 + n * 66


func _process(delta: float) -> void:
	_t += delta
	shake = maxf(0, shake - delta * 0.8)
	for c in chunks:
		c[1].y += 600 * delta
		c[0] += c[1] * delta
		c[2] -= delta * 0.9
	chunks = chunks.filter(func(c): return c[2] > 0)
	canvas.queue_redraw()


func _noise(x: int, y: int) -> float: return fposmod(sin(x * 12.9898 + y * 78.233 + float(planet.seed)) * 43758.5453, 1.0)


func _paint() -> void:
	var off := (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 10 * shake).round()
	canvas.draw_set_transform(off)
	var c := []
	for h in planet.colors: c.append(Color(h))
	var ore := Color(Content.data.materials[site.give].color)
	canvas.draw_rect(Rect2(-20, -20, 1320, 760), Color(planet.atmos).darkened(0.78))
	for i in 5: canvas.draw_rect(Rect2(-20, 90 + i * 32, 1320, 34), Color(planet.atmos).darkened(0.72 - i * 0.07))
	for i in 34:
		var p := Vector2(_noise(i, 3) * 1300, fposmod(_noise(i, 9) * 260 + _t * (30 + 50 * _noise(i, 5)), 250))
		canvas.draw_rect(Rect2(p.round(), Vector2(3, 6 if site.planet == "scald" else 3)), Color(ore if site.planet == "scald" else Color.WHITE, 0.5))
	for x in range(-2, 162):
		var top := 248 + int(sin(x * 0.13) * 2 + sin(x * 0.31) * 2) * CELL
		if absf(x * CELL - 400) < 60: top = 248
		for y in range(top / CELL, 92):
			var layer := (y * CELL - 250) / 66.0
			var n := _noise(x, y)
			var shade: Color = c[0].lerp(c[1], clampf(0.9 - layer * 0.12, 0.1, 1)).lightened(0.04 if n > 0.6 else 0.0)
			if absf(fposmod(layer, 1.0)) < 0.13: shade = shade.darkened(0.25)
			if y * CELL == top: shade = c[2]
			if n > 0.965 - layer * 0.008: shade = ore.darkened(0.15 + 0.2 * _noise(y, x)).lightened(0.12 * maxf(0, sin(_t * 2 + x)))
			if absf(x * CELL + 4 - 400) < 22 and y * CELL < _layer_y(drone_y) - 6: shade = Color(0.03, 0.03, 0.06)
			canvas.draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), shade)
	var dy := _layer_y(drone_y) - 12
	canvas.draw_rect(Rect2(398, 150, 4, dy - 160), Color("8a97b0"))
	canvas.draw_rect(Rect2(364, 140, 72, 14), Color("5a6a86"))
	canvas.draw_rect(Rect2(372, 128, 56, 14), Color("e8a33d"))
	canvas.draw_rect(Rect2(356, 154, 8, 94), Color("4a5870"))
	canvas.draw_rect(Rect2(436, 154, 8, 94), Color("4a5870"))
	if not wrecked:
		canvas.draw_circle(Vector2(400, dy - 6), 60, Color(1, 0.85, 0.5, 0.10))
		canvas.draw_rect(Rect2(382, dy - 34, 36, 24), Color("d8dfec"))
		canvas.draw_rect(Rect2(382, dy - 18, 36, 8), Color("8a97b0"))
		canvas.draw_rect(Rect2(390, dy - 30, 8, 8), Color("7fe0ff"))
		canvas.draw_rect(Rect2(402, dy - 30, 8, 8), Color("7fe0ff"))
		var w := 14 if int(_t * 16) % 2 == 0 or not working else 9
		for i in 3: canvas.draw_rect(Rect2(400 - w + i * 4, dy - 10 + i * 6, (w - i * 4) * 2, 6), Color("ffc65a") if (i + int(_t * 16)) % 2 == 0 else Color("a8782c"))
	else:
		for i in 8: canvas.draw_rect(Rect2(376 + _noise(i, 2) * 46, dy - 14 - fposmod(_t * 40 + i * 11, 80), 6, 6), Color(0.6, 0.6, 0.65, 0.4))
	for k in chunks: canvas.draw_rect(Rect2(k[0].round(), Vector2(8, 8)), Color(ore, k[2]))
	canvas.draw_set_transform(Vector2.ZERO)
