class_name Battle
extends Node
## Plays a fight: asks the player for orders, runs BattleModel, and stages every event in 3D.

signal chosen(what)
const STATUS := {"guard": ["Cover", "9fd0ff"], "taunt": ["Taunt", "ffb070"], "turret": ["Kevin", "ffe08a"], "marked": ["Marked", "ff7a6a"], "weak": ["Weak", "c0a0d8"], "burn": ["Burn", "ff8a4a"], "corroded": ["Corroded", "b0e85a"], "haste": ["Hurry", "8fe0d8"], "broken": ["BROKEN", "ffffff"]}
var model := BattleModel.new()
var stage: Stage
var fx := Fx.new()
var ui := CanvasLayer.new()
var rigs := {}          # unit key -> model
var plates := {}        # unit key -> widgets floating over enemies
var cards := {}         # unit key -> widgets in the party panel
var kevins := {}
var autoplay := false
var cinematic := false        # hides name tags while the camera shows off
var auto_rng := 0
var encounter: Dictionary
var timeline := UI.hbox(5)
var menu := UI.vbox(5)
var menu_panel: PanelContainer
var party_box := UI.vbox(6)
var info := UI.rich("", 17, 380)
var info_panel: PanelContainer
var logbox := UI.rich("", 16, 560)
var tray := DiceTray.new()
var cue_box := UI.hbox(6)
var spot_bar := UI.bar(0, 100, UI.GOLD, Vector2(230, 14))
var banner := UI.label("", 44, UI.GOLD, UI.MARQUEE)
var bars: Array[ColorRect] = []
var help := UI.label("", 16, UI.DIM)
var _log := []
var _picker := {}
var _reticle: MeshInstance3D


func _init(enc: Dictionary) -> void:
	encounter = enc
	model.setup(Game.party(), enc.enemies, {"stage": enc.stage, "story": Game.s.difficulty == "story", "spotlight": 20 if Game.hero().get("background", "") == "understudy" else 0, "seed": randi()})
	if Game.s.rooms.has("workshop"):
		for u in model.alive(0): u.damage += 1
	if enc.get("boss", false) and Game.flag("boss_shaken"):
		var b: Dictionary = model.alive(1)[0]
		b.shield -= 2
		b.time += 20.0


func _ready() -> void:
	stage = Stage.new(encounter.stage)
	add_child(stage)
	stage.add_child(fx)
	fx.shake.connect(stage.shake)
	add_child(ui)
	for u in model.units:
		_add_rig(u)
	_build_ui()
	_reticle = Kit.add(stage, Kit.ring(0.75, 0.035), Kit.glow(UI.GOLD, 2.0))
	_reticle.visible = false


# ---- Staging

func _slot(u: Dictionary) -> Vector3:
	var mates: Array = model.units.filter(func(x): return x.side == u.side and x.row == u.row and (x.hp > 0 or x.side == 0))
	if not mates.has(u):
		mates.append(u)
	var i := mates.find(u)
	var x := 2.3 if u.row == "front" else 4.3
	if u.get("boss", false): x = 3.0
	var z := (i - (mates.size() - 1) / 2.0) * 1.75
	return Vector3((x + absf(z) * 0.18) * (-1 if u.side == 0 else 1), 0, z + 0.3)


func _add_rig(u: Dictionary) -> void:
	var r: Node3D = Rig.new(u.look) if u.side == 0 else Machines.new(u.rig)
	stage.add_child(r)
	r.position = _slot(u)
	r.rotation_degrees.y = 78 if u.side == 0 else -78
	rigs[u.key] = r
	if u.side == 1:
		_add_plate(u)


func _place(time := 0.45) -> void:
	for u in model.units:
		if rigs.has(u.key) and (u.hp > 0 or u.side == 0):
			create_tween().tween_property(rigs[u.key], "position", _slot(u), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _color(type: String) -> Color:
	return UI.TYPE_COLORS.get(type, Color.WHITE)


# ---- Interface

func _build_ui() -> void:
	var r := Control.new()
	r.theme = UI.theme()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	for k in plates:
		r.add_child(plates[k].root)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.size = Vector2(1280, 90)
		b.position = Vector2(0, -90 if i == 0 else 720)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(b)
		bars.append(b)
	var top := UI.panel(timeline, Color("0d1122d0"))
	top.position = Vector2(20, 14)
	r.add_child(top)
	var cv := UI.vbox(4)
	cv.add_child(UI.label("Ottoline's cue", 15, UI.DIM))
	cv.add_child(cue_box)
	cv.add_child(UI.label("Spotlight", 15, UI.DIM))
	cv.add_child(spot_bar)
	var cp := UI.panel(cv, Color("0d1122d0"))
	r.add_child(cp)
	cp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	cp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu_panel = UI.panel(menu)
	menu_panel.custom_minimum_size = Vector2(300, 0)
	r.add_child(menu_panel)
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	menu_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu_panel.visible = false
	info_panel = UI.panel(info, Color("10152af0"))
	r.add_child(info_panel)
	info_panel.visible = false
	info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	info_panel.offset_left = 334
	var pp := UI.panel(party_box, Color("0d1122d8"))
	r.add_child(pp)
	for u in model.units:
		if u.side == 0: _add_card(u)
	pp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	pp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	r.add_child(logbox)
	logbox.position = Vector2(24, 92)
	logbox.add_theme_color_override("font_shadow_color", Color.BLACK)
	r.add_child(tray)
	tray.position = Vector2(312, 484)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 12)
	banner.add_theme_color_override("font_outline_color", Color("0d0b16"))
	r.add_child(banner)
	banner.size = Vector2(1280, 60)
	banner.position = Vector2(0, 170)
	banner.modulate.a = 0
	help.position = Vector2(24, 691)
	help.add_theme_constant_override("outline_size", 5)
	help.add_theme_color_override("font_outline_color", UI.INK)
	r.add_child(help)
	_refresh()


func _add_plate(u: Dictionary) -> void:
	var v := UI.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := UI.label(u.name, 15, UI.TEXT, UI.BOLD)
	n.add_theme_constant_override("outline_size", 6)
	n.add_theme_color_override("font_outline_color", Color("0d0b16"))
	var hp := UI.bar(u.hp, u.max, UI.BAD, Vector2(150 if not u.boss else 260, 9))
	var row := UI.rich("", 15, 220)
	v.add_child(n)
	v.add_child(hp)
	v.add_child(row)
	plates[u.key] = {"root": v, "hp": hp, "row": row, "unit": u}
	if is_inside_tree() and ui.get_child_count() > 0:
		ui.get_child(0).add_child(v)
		ui.get_child(0).move_child(v, 0)


func _add_card(u: Dictionary) -> void:
	var v := UI.vbox(2)
	var h := UI.hbox(8)
	var n := UI.label(u.name, 17, UI.TEXT, UI.BOLD)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var num := UI.label("", 16, UI.DIM)
	h.add_child(n)
	h.add_child(num)
	v.add_child(h)
	var hp := UI.bar(u.hp, u.max, UI.GOOD, Vector2(270, 9))
	v.add_child(hp)
	var st := UI.rich("", 14, 270)
	v.add_child(st)
	party_box.add_child(v)
	cards[u.key] = {"name": n, "num": num, "hp": hp, "status": st}


func _status_text(u: Dictionary) -> String:
	var t := []
	for s in u.status:
		t.append("[color=#%s]%s[/color]" % [STATUS[s][1], STATUS[s][0]])
	return "  ".join(t)


func _refresh() -> void:
	for u in model.units:
		if u.side == 0:
			var c: Dictionary = cards[u.key]
			c.num.text = "%d / %d" % [u.hp, u.max] if u.hp > 0 else "DOWN"
			create_tween().tween_property(c.hp, "value", u.hp, 0.3)
			c.hp.get_theme_stylebox("fill").bg_color = UI.GOOD if u.hp > u.max * 0.4 else (UI.GOLD if u.hp > u.max * 0.2 else UI.BAD)
			c.name.add_theme_color_override("font_color", UI.GOLD if model.active == u else (UI.TEXT if u.hp > 0 else UI.DIM))
			var ap := ""
			if model.active == u and u.hp > 0:
				ap = "[color=#ffc65a]" + "● ".repeat(u.ap) + "[/color][color=#4a5678]" + "● ".repeat(maxi(0, 3 - u.ap)) + "[/color]  "
			c.status.text = ap + "[color=#95a2c0]%s row[/color]  " % u.row.capitalize() + _status_text(u)
		elif plates.has(u.key):
			var p: Dictionary = plates[u.key]
			create_tween().tween_property(p.hp, "value", u.hp, 0.3)
			var w := ""
			if u.shield_max > 0:
				w = "[color=#9fd0ff]" + "◆".repeat(u.shield) + "[/color][color=#3f4f78]" + "◆".repeat(u.shield_max - u.shield) + "[/color] "
			for t in u.weak:
				w += "[color=#%s]%s[/color] " % [_color(t).to_html(false), t.capitalize()]
			p.row.text = "[outline_size=6][outline_color=#0d0b16]" + w + "\n" + _status_text(u) + "[/outline_color][/outline_size]"
	UI.clear(timeline)
	var i := 0
	for u in model.forecast(10):
		timeline.add_child(_chip(u, i == 0))
		i += 1
	UI.clear(cue_box)
	for k in model.cue.size():
		if k > 0: cue_box.add_child(UI.label("then", 14, UI.DIM))
		var done: bool = k < model.cue_step
		cue_box.add_child(UI.label(("✓ " if done else "") + model.cue[k].capitalize(), 19, UI.DIM if done else _color(model.cue[k]), UI.BOLD))
	create_tween().tween_property(spot_bar, "value", model.spotlight, 0.3)


func _chip(u: Dictionary, now: bool) -> Control:
	var tex: Texture2D = null
	if u.id == "hero":
		tex = Game.get_meta("hero_sheet") if Game.has_meta("hero_sheet") else null
	else:
		tex = load("res://art/ch_%s.png" % (u.rig if u.side == 1 else u.id))
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(Baker.FW * 8 + 12, 6 if u.side == 0 else 16, 32, 32)
	var t := TextureRect.new()
	t.texture = a
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(48, 48) if now else Vector2(38, 38)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("223258") if u.side == 0 else Color("4a2030"), UI.GOLD if now else Color("4a5678"), 2, 5, 1))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.tooltip_text = u.name
	p.add_child(t)
	return p


func _process(_d: float) -> void:
	var taken: Array[Rect2] = []
	for k in plates:
		var u: Dictionary = plates[k].unit
		var r: Node3D = rigs[k]
		var top := r.global_position + Vector3(0, 2.45 * r.height + (0.35 if u.boss else 0.0), 0)
		if u.rig == "drone": top.y = 2.25
		var s := stage.cam.unproject_position(top)
		var node: Control = plates[k].root
		# Unprojected in window pixels, so convert to the scaled interface.
		var k2: Vector2 = ui.get_child(0).get_viewport_rect().size / Vector2(stage.cam.get_viewport().get_visible_rect().size)
		node.position = (s * k2 - Vector2(75, 40)).clamp(Vector2(4, 96), Vector2(1030, 560))
		if node.position.x > 770: node.position.y = maxf(node.position.y, 134)      # stay clear of the cue panel
		node.visible = u.hp > 0 and not cinematic and not stage.cam.is_position_behind(top) and Rect2(-40, -40, 1360, 800).has_point(s * k2)
		if not node.visible: continue
		# Name tags step aside rather than overlap.
		var box := Rect2(node.position, Vector2(230, 58))
		for i in 4:
			for other in taken:
				if box.intersects(other): box.position.y = other.position.y - 60 if other.position.y > (200 if box.position.x > 770 else 160) else other.end.y + 2
		taken.append(box)
		node.position = box.position
	if _reticle.visible:
		_reticle.rotate_y(_d * 2.0)


func say(text: String) -> void:
	_log.append(text)
	logbox.text = "[outline_size=6][outline_color=#0d0b16]" + "\n".join(_log.slice(-3)) + "[/outline_color][/outline_size]"


func show_banner(text: String, time := 1.2, color := UI.GOLD) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	var t := create_tween()
	t.tween_property(banner, "modulate:a", 1.0, 0.15)
	t.tween_interval(time)
	t.tween_property(banner, "modulate:a", 0.0, 0.3)


func letterbox(on: bool) -> void:
	cinematic = on
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(bars[0], "position:y", 0.0 if on else -90.0, 0.35)
	t.tween_property(bars[1], "position:y", 630.0 if on else 720.0, 0.35)


func wait(s: float) -> void:
	await get_tree().create_timer(maxf(s, 0.01)).timeout


# ---- The fight

## Runs the whole fight and returns true if the party won.
func run() -> bool:
	var boss: bool = encounter.get("boss", false)
	Sfx.play_music(encounter.get("music", "battle"))
	stage.shot(Vector3(6.5, 1.0, 5.0), Vector3(3.4, 1.4, 0), 0)
	stage.shot(Vector3(2.0, 1.6, 6.0), Vector3(3.0, 1.3 if not boss else 1.8, 0), 1.6 if not boss else 2.6)
	letterbox(true)
	var foes := model.alive(1)
	show_banner(foes[0].name if boss else ("%s and company" % foes[0].name if foes.size() > 1 else foes[0].name), 1.3 if not boss else 2.2)
	await wait(1.7 if not boss else 2.8)
	letterbox(false)
	stage.home(0.8)
	if encounter.get("tutorial", false):
		say("[color=#ffd98a]Ottoline: Hit their weakness to break the shield. My cue is top right.[/color]")
	await wait(0.6)
	while model.winner() < 0:
		await play(model.next_turn())
		var u := model.active
		if model.winner() >= 0:
			break
		if u.hp > 0:
			stage.spot_target = rigs[u.key].position
			if u.side == 0 and not autoplay:
				await _player_turn(u)
			else:
				await _ai_turn(u)
		model.end_turn()
		if model.winner() < 0:
			stage.home()
	await wait(0.8)
	for u in model.units:
		if u.side == 0:
			Game.s.units[u.id].hp = u.hp
	return model.winner() == 0


func _ai_turn(u: Dictionary) -> void:
	await wait(0.25)
	for i in 5:
		if u.hp <= 0 or u.ap <= 0 or model.winner() >= 0:
			return
		var c := model.choose()
		if c.is_empty():
			return
		await play(model.act(c.id, c.target))


func _player_turn(u: Dictionary) -> void:
	Sfx.play("move", 1.3)
	while u.hp > 0 and u.ap > 0 and model.winner() < 0:
		_frame_player(u)
		_refresh()
		var c = await _ask(u)
		_reticle.visible = false
		help.text = ""
		if c == null:
			menu_panel.visible = false
			info_panel.visible = false
			return
		menu_panel.visible = false
		info_panel.visible = false
		if Content.has("items", c.id):
			Game.take(c.id)
		await play(model.act(c.id, c.target))
	_refresh()


## Slides the set to the right so the menu never covers whoever is acting.
func _frame_player(u: Dictionary) -> void:
	stage.shot(Vector3(-2.7, 2.9, 9.8), Vector3(-2.2, 0.95, 0), 0.45, 46)
	stage.spot_target = rigs[u.key].position
	_reticle.visible = true
	_reticle.scale = Vector3.ONE * 0.85
	_reticle.position = rigs[u.key].position + Vector3(0, 0.05, 0)


## Lets the player pick an action and a target. Returns null to end the turn.
func _ask(u: Dictionary) -> Variant:
	var page := "main"
	while true:
		var pick: String = await _menu(u, page)
		if pick == "@end":
			return null
		if pick.begins_with("@"):
			page = pick.trim_prefix("@")
			continue
		var s := model.definition(pick, u)
		var list := model.targets(u, pick)
		var t = list[0]
		if s.target in ["enemy", "ally", "fallen"]:
			t = await _target(u, pick, list)
			if t == null:
				_frame_player(u)
				continue
		return {"id": pick, "target": t}
	return null


func _menu(u: Dictionary, page: String) -> String:
	UI.clear(menu)
	menu_panel.visible = true
	help.text = "Arrows or mouse to choose, Enter to confirm, Esc to go back"
	var head := UI.hbox()
	var nm := UI.label(u.name, 20, UI.GOLD, UI.BOLD)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	head.add_child(UI.label("%d AP" % u.ap, 18, UI.GOLD, UI.BOLD))
	menu.add_child(head)
	var first: Button = null
	var ids := []
	if page == "main":
		if model.spotlight >= 100: ids.append(u.show)
		ids += u.skills + ["guard", "shift"]
	else:
		for id in Game.s["items"]:
			if Content.item(id).slot == "use": ids.append(id)
	for id in ids:
		var s := model.definition(id, u)
		var why := model.blocked(u, id)
		var text: String = s.get("label", s.name)
		if s.has("item"): text += "  x%d" % Game.s["items"][id]
		if s.has("uses"): text += "  (%d left)" % (int(s.uses) - int(u.uses.get(id, 0)))
		var b := UI.button("", func(): chosen.emit(id))
		b.disabled = why != ""
		b.custom_minimum_size = Vector2(300, 36)
		var h := UI.hbox()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col := UI.TEXT if why == "" else Color("5f6a88")
		var l := UI.label(text, 18, UI.GOLD if s.get("showstopper", false) else col, UI.BOLD)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		if s.has("type") and s.type != "":
			h.add_child(UI.label(s.type.capitalize() if s.type != "random" else "???", 14, _color(s.type) if why == "" else col))
		if not s.get("showstopper", false): h.add_child(UI.label("●".repeat(int(s.get("cost", 0))), 14, UI.GOLD if why == "" else col))
		b.add_child(h)
		b.focus_entered.connect(_describe.bind(s, why))
		b.mouse_entered.connect(_describe.bind(s, why))
		menu.add_child(b)
		if first == null and why == "": first = b
	var row := UI.hbox()
	if page == "main":
		var it := UI.button("Items", func(): chosen.emit("@items"))
		it.disabled = not Game.s["items"].keys().any(func(i): return Content.item(i).slot == "use")
		row.add_child(it)
		row.add_child(UI.button("End turn", func(): chosen.emit("@end")))
	else:
		row.add_child(UI.button("Back", func(): chosen.emit("@main")))
	for b in row.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_child(row)
	menu_panel.reset_size()
	menu_panel.position.y = 680 - menu_panel.get_combined_minimum_size().y
	if first == null: first = row.get_child(row.get_child_count() - 1)
	UI.focus(first)
	_picker = {"page": page}
	var c = await chosen
	_picker = {}
	return c


func _describe(s: Dictionary, why: String) -> void:
	var t := "[b]%s[/b]" % s.get("label", s.name)
	if s.has("dice"):
		t += "   [color=#ffd98a]%s[/color]" % s.dice
	t += "\n[color=#c8d0e4]%s[/color]" % s.get("desc", "")
	if why != "":
		t += "\n[color=#ff7a6a]%s[/color]" % why
	_show_info(t)


func _show_info(t: String) -> void:
	info.text = t
	info_panel.visible = true
	info_panel.reset_size()
	info_panel.position = Vector2(342, 680 - info_panel.get_combined_minimum_size().y)


func _target(u: Dictionary, id: String, list: Array) -> Variant:
	menu_panel.visible = false
	var i := 0
	var s := model.definition(id, u)
	if s.target == "enemy":
		# Start on whoever is most tempting.
		for k in list.size():
			if list[k].status.has("broken") or (list[k].weak.has(s.get("type", "")) and not list[i].status.has("broken")):
				i = k
	_picker = {"list": list, "index": i, "id": id, "unit": u}
	help.text = "Left and right to pick a target, Enter to confirm, Esc to go back"
	_show_target()
	var c = await chosen
	_reticle.visible = false
	info_panel.visible = false
	_picker = {}
	return null if c is String else c


func _show_target() -> void:
	var t: Dictionary = _picker.list[_picker.index]
	var u: Dictionary = _picker.unit
	_reticle.visible = true
	_reticle.position = rigs[t.key].position + Vector3(0, 0.06, 0)
	_reticle.scale = Vector3.ONE * (1.6 if t.get("boss", false) else 1.0)
	stage.spot_target = rigs[t.key].position
	stage.shot(Vector3(-1.5 if t.side == 1 else 1.0, 2.4, 7.6), Vector3(rigs[t.key].position.x * 0.45, 1.0, 0), 0.35)
	var s := model.definition(_picker.id, u)
	if s.kind == "attack" and t.side == 1:
		var p := model.preview(u, _picker.id, t)
		var txt := "[b]%s[/b] on [b]%s[/b]\n" % [s.get("label", s.name), t.name]
		txt += "[color=#%s][b]%d%% to hit[/b][/color]   need %d on a d20\n" % [(UI.GOOD if p.chance >= 65 else (UI.GOLD if p.chance >= 45 else UI.BAD)).to_html(false), p.chance, maxi(2, p.target - Rules.sum(p.mods))]
		var parts := []
		for m in p.mods: parts.append("%s [color=#95a2c0]%s[/color]" % [UI.signed(int(m[1])), m[0]])
		txt += "  ".join(parts) + "  [color=#95a2c0]against Defense %d[/color]\n" % p.target
		txt += "Damage %s%s [color=#%s]%s[/color]" % [p.dice, UI.signed(p.flat), _color(p.type).to_html(false), p.type]
		if p.weak: txt += "  [color=#8fe08a]Weak to this[/color]"
		elif t.shield > 0: txt += "  [color=#95a2c0]Shielded, x0.6[/color]"
		_show_info(txt)
	else:
		_show_info("[b]%s[/b] on [b]%s[/b]\n[color=#c8d0e4]%s[/color]" % [s.name, t.name, s.get("desc", "")])


func _unhandled_input(e: InputEvent) -> void:
	if _picker.is_empty():
		return
	if e.is_action_pressed("ui_cancel") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		if _picker.has("list"): chosen.emit("@back")
		elif _picker.page != "main": chosen.emit("@main")
		return
	if not _picker.has("list"):
		return
	var step := 0
	if e.is_action_pressed("ui_right") or e.is_action_pressed("ui_down") or e.is_action_pressed("right"): step = 1
	if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_up") or e.is_action_pressed("left"): step = -1
	if step != 0:
		_picker.index = posmod(_picker.index + step, _picker.list.size())
		Sfx.play("move")
		_show_target()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		Sfx.play("confirm")
		chosen.emit(_picker.list[_picker.index])
	elif e is InputEventMouse:
		var best := -1
		var gap := 110.0
		for k in _picker.list.size():
			var p := stage.cam.unproject_position(rigs[_picker.list[k].key].center())
			if p.distance_to(e.position) < gap:
				gap = p.distance_to(e.position)
				best = k
		if best >= 0:
			if best != _picker.index:
				_picker.index = best
				Sfx.play("move")
				_show_target()
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				Sfx.play("confirm")
				chosen.emit(_picker.list[_picker.index])


# ---- Playing back events

func play(events: Array) -> void:
	var i := 0
	while i < events.size():
		var e: Dictionary = events[i]
		if e.t == "act":
			var j := i + 1
			await _perform(e, events.slice(j))
			return
		await _event(e)
		i += 1
	_refresh()


func _perform(a: Dictionary, rest: Array) -> void:
	var u: Dictionary = a.unit
	var s: Dictionary = a.skill
	var me: Node3D = rigs[u.key]
	var side := -1.0 if u.side == 0 else 1.0
	var show: bool = s.get("showstopper", false)
	var color := _color(a.type) if a.type != "" else UI.GOOD
	var foes: Array = a.targets.filter(func(t): return t.side != u.side)
	say("[b]%s[/b]: %s" % [u.name, s.get("label", s.name)])
	stage.spot_target = me.position
	if s.kind == "move":
		_place()
		Sfx.play("step")
		await wait(0.45)
		_refresh()
		return
	if show:
		await _showstopper_intro(u, s)
	var start := me.position
	var rolls := rest.filter(func(e): return e.t == "roll")
	if s.kind == "attack":
		var t0: Dictionary = foes[0]
		var goal: Vector3 = rigs[t0.key].position
		if foes.size() > 1: goal = Vector3(3.2 * -side, 0, 0.3)
		# Dice first, so you know the outcome while the blow is on its way.
		if not show:
			stage.shot(Vector3(me.position.x + side * 2.0, 2.0, me.position.z + 3.4), Vector3(lerpf(me.position.x, goal.x, 0.45), 1.1, goal.z * 0.5), 0.45, 48)
			for r in rolls.slice(0, 1 if u.side == 1 else 2):
				await _show_roll(r)
			tray.visible = false
		if s.get("reach", "") == "melee":
			var at := goal + Vector3(side * (1.25 if not t0.get("boss", false) else 1.9), 0, 0.05)
			if me is Rig:
				me.set_stance({"chest": Vector3(20, 0, 0)})
			stage.shot(Vector3(lerpf(at.x, goal.x, 0.3) + side * 0.6, 1.5, goal.z + 4.2), Vector3(lerpf(at.x, goal.x, 0.5), 1.05, goal.z), 0.3, 44)
			var dash := create_tween()
			dash.tween_property(me, "position", at, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			Sfx.play("swing", 0.8)
			await dash.finished
			if me is Rig: me.set_stance({})
			me.play(s.get("anim", "swing"))
			await me.event
			Sfx.play("swing")
		else:
			me.play(s.get("anim", "shoot"))
			await me.event
			stage.shot(Vector3(goal.x + side * 3.6, 1.7, goal.z + 3.6), Vector3(goal.x, 1.1, goal.z), 0.22, 42)
			var hits := foes if s.target == "enemies" else [t0]
			for k in hits.size():
				if k == hits.size() - 1: await fx.travel(s.fx, me.muzzle_position(), rigs[hits[k].key].center(), color)
				else: fx.travel(s.fx, me.muzzle_position(), rigs[hits[k].key].center(), color)
		if show: await wait(0.1)
		for k in rest.size():
			await _event(rest[k], s, color, k)
		await wait(0.45 if not show else 0.9)
		if me.position.distance_to(start) > 0.1:
			create_tween().tween_property(me, "position", start, 0.3).set_trans(Tween.TRANS_QUAD)
			await wait(0.25)
	else:
		stage.shot(Vector3(side * 0.6, 2.0, 5.6), Vector3(side * 3.0, 1.0, 0), 0.45)
		me.play(s.get("anim", "cast"))
		await me.event
		if s.fx == "mark" or s.fx == "arc":
			fx.travel(s.fx, me.muzzle_position(), rigs[a.targets[0].key].center(), color)
		for e in rest:
			await _event(e, s, color)
		await wait(0.55)
	if show:
		stage.blackout(false)
		letterbox(false)
		Engine.time_scale = 1.0
	_refresh()


func _show_roll(r: Dictionary) -> void:
	if r.sure:
		return
	var names := ["HIT", "MISS"]
	await tray.show_check("%s against %s" % [r.unit.name, r.target.name], {"die": r.die, "mods": r.mods, "total": r.total, "target": r.need, "success": r.hit, "crit": r.crit, "fumble": r.fumble}, names)


func _showstopper_intro(u: Dictionary, s: Dictionary) -> void:
	var me: Node3D = rigs[u.key]
	Sfx.play("show")
	letterbox(true)
	stage.blackout(true)
	show_banner(s.name, 1.5)
	var side := 1.0 if u.side == 0 else -1.0
	stage.shot(me.position + Vector3(side * 2.4, 0.7, 1.7), me.position + Vector3(0, 1.45, 0), 0.0, 36)
	stage.shot(me.position + Vector3(side * 1.7, 1.2, 1.3), me.position + Vector3(0, 1.5, 0), 1.3, 32)
	fx.bless(me.position, UI.GOLD)
	await wait(1.35)
	stage.shot(me.position + Vector3(-side * 3.0, 2.2, 3.4), Vector3(side * 2.2, 1.0, 0), 0.25, 54)


func _event(e: Dictionary, s := {}, color := Color.WHITE, _k := 0) -> void:
	match e.t:
		"turn":
			_refresh()
		"roll":
			var r: Node3D = rigs[e.target.key]
			if not e.hit:
				r.play("dodge")
				Sfx.play("miss")
				fx.number(r.center(), "MISS", UI.DIM, 0.9)
				say("  %s misses. %d against %d." % [e.unit.name, e.total, e.need] + (" A natural 1!" if e.fumble else ""))
				await wait(0.3)
		"damage_roll":
			var notes: String = (", " + ", ".join(e.notes)) if not e.notes.is_empty() else ""
			say("  %s %s %s%s = [b]%d[/b] [color=#%s]%s[/color]" % [e.roll.dice, str(e.roll.rolls), UI.signed(e.flat), notes, e.total, _color(e.type).to_html(false), e.type])
		"shield":
			var r: Node3D = rigs[e.unit.key]
			Sfx.play("shield", randf_range(0.95, 1.1), 0.7)
			fx.ring(r.center(), Color("9fd0ff"), 1.3, 0.35, Vector3(90, 0, 0), 0.03)
			_refresh()
		"break":
			var r: Node3D = rigs[e.unit.key]
			fx.shatter(r.center(), Color("bfe0ff"))
			fx.number(r.center() + Vector3(0, 0.5, 0), "BREAK!", Color("bfe0ff"), 1.4)
			Engine.time_scale = 0.35
			await get_tree().create_timer(0.22, true, false, true).timeout
			Engine.time_scale = 1.0
			_refresh()
		"damage":
			var r: Node3D = rigs[e.unit.key]
			var c := _color(e.type)
			fx.impact(s.get("fx", "hit"), r.center(), c, e.crit, e.unit.shield > 0)
			r.flash()
			if e.hp > 0: r.play("hit")
			fx.number(r.center(), str(e.amount) + ("!" if e.crit else ""), UI.GOLD if e.crit else c, 1.5 if e.crit else (1.15 if e.amount > 14 else 1.0))
			if s.is_empty(): say("%s: %d %s to %s" % [e.source, e.amount, e.type, e.unit.name])
			_refresh()
			if e.crit:
				Engine.time_scale = 0.3
				await get_tree().create_timer(0.18, true, false, true).timeout
				Engine.time_scale = 1.0
			await wait(0.22)
		"ko":
			var r: Node3D = rigs[e.unit.key]
			say("[color=#ffd98a]%s is %s.[/color]" % [e.unit.name, "down" if e.unit.side == 0 else "out of business"])
			r.play("fall", true)
			if e.unit.side == 1:
				await wait(0.4)
				fx.shatter(r.center() - Vector3(0, 0.5, 0), Color(Machines.GLAZE.get(e.unit.rig, ["d8cfc0", "", "ff9a4a"])[2]))
				var t := create_tween()
				t.tween_property(r, "scale", Vector3.ONE * 0.01, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
				t.tween_callback(r.hide)
			await wait(0.35)
			_refresh()
		"revive":
			rigs[e.unit.key].play("cheer")
		"heal":
			var r: Node3D = rigs[e.unit.key]
			Sfx.play("heal", randf_range(0.95, 1.05), 0.7)
			fx.bless(r.position, Color("8fffa8"))
			fx.number(r.center(), "+%d" % e.amount, UI.GOOD)
			say("  %s %s heals %s for [b]%d[/b]" % [e.roll.dice, str(e.roll.rolls), e.unit.name, e.amount])
			_refresh()
			await wait(0.18)
		"status":
			var r: Node3D = rigs[e.unit.key]
			var st: Array = STATUS[e.status]
			fx.number(r.center() + Vector3(0, 0.25, 0), st[0], Color(st[1]), 0.8)
			if e.status in ["guard", "taunt", "haste"]:
				fx.dome(r.position, Color(st[1]))
				Sfx.play("shield", 0.8, 0.6)
			if e.status == "turret": _kevin(e.unit)
			_refresh()
			await wait(0.12)
		"turret":
			var k: Node3D = kevins.get(e.unit.key)
			if k:
				stage.shot(Vector3(0.0, 2.2, 6.8), Vector3(0.6, 0.9, 0), 0.3)
				await wait(0.3)
				var at: Vector3 = k.global_position + Vector3(0.3, 0.62, 0)
				for i in 3:
					fx.travel("tracer", at, rigs[e.target.key].center(), Color.WHITE)
					await wait(0.09)
				if not e.unit.status.has("turret") or e.unit.status.turret <= 1:
					kevins.erase(e.unit.key)
					var t := create_tween()
					t.tween_interval(0.5)
					t.tween_property(k, "scale", Vector3.ONE * 0.01, 0.3)
					t.tween_callback(k.queue_free)
		"reshield":
			var r: Node3D = rigs[e.unit.key]
			fx.dome(r.position, Color("9fd0ff"))
			Sfx.play("shield", 0.7)
			_refresh()
			await wait(0.2)
		"cue":
			Sfx.play("cue", 1.0 if not e.done else 1.3)
			if e.done:
				show_banner("On cue!", 0.7)
				Sfx.play("applause", 1.0, 0.35)
			_refresh()
		"cue_new", "delay", "drain":
			_refresh()
		"note":
			say("[color=#8fe0d8]%s[/color]" % e.text)
		"summon":
			_add_rig(e.unit)
			_place()
			var r: Node3D = rigs[e.unit.key]
			fx.burst(r.position + Vector3(0, 1, 0), Color("efe6cc"), 40, 5, 0.12, 0.8)
			Sfx.play("stamp")
			_refresh()
			await wait(0.4)
		"phase":
			var r: Node3D = rigs[e.unit.key]
			letterbox(true)
			stage.shot(r.position + Vector3(-3.6, 1.0, 2.6), r.position + Vector3(0, 1.8, 0), 0.4, 46)
			Sfx.play("boom", 0.7)
			stage.shake(0.8)
			fx.ring(r.position + Vector3(0, 0.1, 0), Color("d08bff"), 6, 1.0)
			say("[color=#d08bff]%s: %s[/color]" % [e.unit.name, e.line])
			show_banner("New shield, new weaknesses", 1.6, Color("d08bff"))
			_refresh()
			await wait(2.0)
			letterbox(false)


func _kevin(u: Dictionary) -> void:
	if kevins.has(u.key):
		return
	var k := Node3D.new()
	var steel := Kit.mat(Color("8d97a5"), {"gloss": 0.8})
	var body := Kit.mat(Color("d8a83a"))
	for i in 3:
		Kit.add(k, Kit.limb(0.035, 0.025, 0.42), steel, Vector3(0, 0.42, 0), Vector3(28 * cos(i * 2.1), 0, 28 * sin(i * 2.1)))
	Kit.add(k, Kit.box(0.34, 0.26, 0.3), body, Vector3(0, 0.6, 0))
	for z in [0.07, -0.07]:
		Kit.add(k, Kit.tube(0.03, 0.03, 0.36), steel, Vector3(0.3, 0.6, z), Vector3(0, 0, 90))
	Kit.add(k, Kit.ball(0.075), Kit.mat(Color.WHITE), Vector3(0.12, 0.76, 0.05))
	Kit.add(k, Kit.ball(0.035), Kit.mat(Color("14141c")), Vector3(0.185, 0.77, 0.06))
	stage.add_child(k)
	k.position = _slot(u) + Vector3(0.8, 0, 0.75)
	kevins[u.key] = k
	var t := create_tween()
	t.tween_property(k, "scale", Vector3.ONE, 0.4).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("stamp", 1.4)
