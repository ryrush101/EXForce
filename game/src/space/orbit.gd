class_name OrbitView
extends Control
## In orbit: tune the sensors, send drones down, or land.

const BANDS := {"mineral": ["Minerals", "ffb45a"], "life": ["Life", "8fe08a"], "signal": ["Signals", "7fd8ff"]}
var space: Space
var id: String
var def: Dictionary
var rec: Dictionary
var globe: ColorRect
var tender := Tender.new(128, 6.2, -20)
var ship := TextureRect.new()
var side := UI.vbox(9)
var note := UI.rich("", 19, 700)
var note_panel: PanelContainer
var scan: ScanDial
var dig: MiningView
var busy := false
var auto_scan := false
var _t := 0.0


func _init(s: Space, planet: String) -> void:
	space = s
	id = planet
	theme = UI.theme()
	def = Content.data.planets[id]
	rec = Game.s.planets[id]
	mouse_filter = Control.MOUSE_FILTER_STOP
	globe = Space.planet_rect(id, 760, 190)
	globe.position = Vector2(40, 10)
	add_child(globe)
	add_child(tender)
	ship.texture = tender.get_texture()
	ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship.size = Vector2(256, 256)
	ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tender.heading(Vector2(0.95, 0.35))
	tender.thrust = 0.25
	add_child(ship)
	var t := UI.title(def.name, 44)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", UI.INK)
	t.position = Vector2(40, 60)
	add_child(t)
	var b := UI.label(def.blurb, 19)
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_color_override("font_outline_color", UI.INK)
	b.position = Vector2(42, 116)
	add_child(b)
	var p := UI.panel(side)
	p.position = Vector2(862, 262)
	p.custom_minimum_size = Vector2(390, 0)
	add_child(p)
	note_panel = UI.panel(note, Color("0d1122ee"))
	note_panel.position = Vector2(40, 540)
	note_panel.custom_minimum_size = Vector2(740, 0)
	note_panel.visible = false
	add_child(note_panel)


func _ready() -> void:
	_menu()


func _process(delta: float) -> void:
	_t += delta
	ship.position = Vector2(560 + sin(_t * 0.4) * 14, 330 + sin(_t * 0.7) * 8)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("060814"))
	for s in space.stars:
		var p := Vector2(fposmod(s[0].x - _t * 5 * s[1], 1400) - 60, s[0].y - 60).round()
		draw_rect(Rect2(p, Vector2(2, 2)), Color(s[2], 0.35 + 0.35 * sin(_t * 1.4 + s[3])))


func say(text: String, color := "ffd98a", who := "Ottoline") -> void:
	note.text = ("[color=#%s]%s:[/color] " % [color, who] if who != "" else "") + text
	note_panel.visible = true
	note_panel.reset_size()


func _menu() -> void:
	busy = false
	UI.clear(side)
	side.add_child(UI.label("Sensors", 20, UI.GOLD, UI.BOLD))
	var first: Button = null
	for b in BANDS:
		var done: bool = rec.bands.has(b)
		var btn := UI.button("%s%s" % ["✓  " if done else "", BANDS[b][0]] + ("" if done else "   (unscanned)"), func(): _scan(b) if not rec.bands.has(b) else say(def.bands[b].hit))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", Color(BANDS[b][1]) if not done else UI.GOOD)
		side.add_child(btn)
		if first == null and not done: first = btn
	if not rec.sites.is_empty():
		side.add_child(UI.label("Sites", 20, UI.GOLD, UI.BOLD))
		for sid in rec.sites:
			var s: Dictionary = Content.data.sites[sid]
			var btn := UI.button(("Land: " if s.kind == "land" else "Mine: ") + s.name + ("" if s.kind == "land" else "   (%s)" % Content.data.materials[s.give].name), func(): _land(s) if s.kind == "land" else _mine(sid))
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			side.add_child(btn)
			if first == null: first = btn
	var leave := UI.button("Leave orbit", space.leave_orbit)
	leave.alignment = HORIZONTAL_ALIGNMENT_LEFT
	side.add_child(leave)
	var helm := UI.button("Leave the helm and walk the ship", func(): space.leave())
	helm.alignment = HORIZONTAL_ALIGNMENT_LEFT
	side.add_child(helm)
	seat(side.get_parent())
	UI.focus(first if first else leave)


## Panels sit at the bottom right, clear of the quest list.
static func seat(p: PanelContainer) -> void:
	p.reset_size()
	p.position = Vector2(1254 - p.size.x, 680 - p.get_combined_minimum_size().y)


func back() -> void:
	if dig or busy: return
	if scan:
		scan.queue_free()
		scan = null
		side.get_parent().visible = true
		_menu()
	else:
		space.leave_orbit()


## Everyone aboard helps from orbit, whether or not they are in the away team.
static func crew_best(attr: String) -> Dictionary:
	var best := {}
	for u in Game.s.units.values():
		if best.is_empty() or int(u.attrs[attr]) > int(best.attrs[attr]): best = u
	return best


# ---- Scanning

func _scan(band: String) -> void:
	note_panel.visible = false
	side.get_parent().visible = false
	var m: ShaderMaterial = globe.material
	scan = ScanDial.new(BANDS[band][0], Color(BANDS[band][1]), float(def.bands[band].tune), int(def.bands[band].dc))
	add_child(scan)
	seat(scan)
	scan.sweep.connect(func(v): m.set_shader_parameter("sweep", v))
	scan.locked.connect(_locked.bind(band))


func _locked(quality: int, band: String) -> void:
	busy = true
	var b: Dictionary = def.bands[band]
	var u := crew_best("wits")
	var extra := [["Tuning", quality]]
	if Game.hero().get("background", "") == "surveyor": extra.append(["Survey brat", 2])
	var miss := int(rec.get("miss_" + band, 0))
	if miss > 0: extra.append(["Second look", miss])
	var r := Rules.check(Game.check_mods(u, "wits", extra), int(b.dc), Game.rng)
	Sfx.play("scan")
	await space.main.show_check("%s reads the %s band" % [u.name, BANDS[band][0].to_lower()], r)
	scan.queue_free()
	scan = null
	globe.material.set_shader_parameter("sweep", -1.0)
	side.get_parent().visible = true
	if not r.success:
		rec["miss_" + band] = miss + 2
		say("Nothing but static and my own good taste. Tune it again. We know where not to look now, so the next roll is easier.")
		_menu()
		return
	Sfx.play("secret")
	rec.bands[band] = true
	if not rec.scanned:
		rec.scanned = true
		if Content.data.log.has(id) and id != "lull": Game.log_entry(id)
	say(b.hit)
	if b.has("log"): Game.log_entry(b.log)
	if b.has("give"): Game.give(b.give)
	for f in b.get("finds", []):
		if not rec.sites.has(f):
			rec.sites.append(f)
			Game.toast.emit("Site found: " + Content.data.sites[f].name, UI.GOLD)
			if f == "land_lull": Game.quest("survey", 3)
	space.main.announce(Game.add_xp(8))
	Game.changed.emit()
	_menu()


# ---- Mining and landing

func _mine(sid: String) -> void:
	note_panel.visible = false
	side.get_parent().visible = false
	dig = MiningView.new(self, sid)
	add_child(dig)
	dig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func end_mine(line: String) -> void:
	dig.queue_free()
	dig = null
	side.get_parent().visible = true
	say(line)
	_menu()
	space.main.autosave()


func _land(s: Dictionary) -> void:
	busy = true
	for c in side.get_children(): if c is Button: c.disabled = true
	Game.s.party = ["hero", "bao", "wren", "idris"]
	Sfx.play("airlock")
	space.main.go_world(s.map, s.spawn)
