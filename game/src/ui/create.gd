class_name CreateScreen
extends Control
## Make your clerk: look, class, background, then roll for attributes with the dice in plain sight.

const NAMES := ["Remy Oduya", "Tamsin Vale", "Kit Marlowe-Reyes", "Joss Abernathy", "Noor Castellan", "Pip Lindqvist", "Dara Okonkwo", "Sol Whitlock"]
const STEPS := ["Look", "Class", "Background", "Attributes"]
const HAIR := {"short": "Short", "bob": "Bob", "bun": "Bun", "locs": "Locs", "buzz": "Buzzed", "wild": "Wild"}
var main: Main
var step := 0
var pick := {"name": NAMES[0], "class": "breacher", "background": "clerk", "attrs": {}, "difficulty": "tactical"}
var look := {"skin": Rig.SKINS[1], "hair": Rig.HAIRS[0], "hair_style": "short", "suit": Rig.SUITS[0], "trim": "ffc65a", "weapon": "", "glasses": false, "beard": false, "build": 1.0, "height": 1.0}
var preview := ModelView.new(Vector2(470, 610))
var page := UI.vbox(12)
var tabs := UI.hbox(8)
var foot := UI.hbox(10)
var rerolls := 3
var rows := {}
var rolling := false
var next: Button


func _init(m: Main) -> void:
	main = m
	pick.name = NAMES.pick_random()
	var bg := ColorRect.new()
	bg.color = Color("0b0f1e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var glow := TextureRect.new()
	glow.texture = LightMap.blob()
	glow.modulate = Color("3a4f9a70")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(-140, 0)
	glow.size = Vector2(820, 820)
	add_child(glow)
	var t := UI.title("Sign here, clerk", 40)
	t.position = Vector2(40, 22)
	add_child(t)
	preview.position = Vector2(40, 86)
	add_child(preview)
	tabs.position = Vector2(540, 36)
	add_child(tabs)
	var p := UI.panel(page)
	p.position = Vector2(540, 92)
	p.custom_minimum_size = Vector2(700, 530)
	add_child(p)
	foot.position = Vector2(540, 640)
	foot.custom_minimum_size.x = 700
	foot.alignment = BoxContainer.ALIGNMENT_END
	add_child(foot)


func _ready() -> void:
	_show()


func _refresh_model() -> void:
	var l := look.duplicate()
	l.weapon = Content.cls(pick["class"]).rig if step > 0 else ""
	preview.show_look(l)


func _show() -> void:
	UI.clear(tabs)
	for i in STEPS.size():
		var l := UI.label("%d  %s" % [i + 1, STEPS[i]], 18, UI.GOLD if i == step else UI.DIM, UI.BOLD if i == step else UI.BODY)
		l.custom_minimum_size.x = 150
		tabs.add_child(l)
	UI.clear(page)
	UI.clear(foot)
	foot.add_child(UI.button("Back", func(): step -= 1; _show() if step >= 0 else main.show_title()))
	next = UI.button("Next" if step < 3 else "Report for duty", _next)
	next.custom_minimum_size.x = 180
	foot.add_child(next)
	[_look_page, _class_page, _background_page, _dice_page][step].call()
	_refresh_model()
	if step != 0: UI.focus(next)


func _next() -> void:
	if step < 3:
		step += 1
		_show()
		return
	if rolling:
		return
	next.disabled = true
	var attrs := {}
	for a in Rules.ATTRS:
		attrs[a] = Rules.attribute_from_dice(rows[a].dice[0].value + rows[a].dice[1].value)
	Game.s.difficulty = pick.difficulty
	Game.create_hero({"name": pick.name, "class": pick["class"], "background": pick.background, "attrs": attrs, "look": look})
	main.begin()


# ---- Pages

func _heading(text: String) -> void:
	page.add_child(UI.label(text, 15, UI.DIM))


func _swatches(text: String, colors: Array, key: String) -> void:
	_heading(text)
	var h := UI.hbox(8)
	for c in colors:
		var b := UI.button("", func(): look[key] = c; _show_look())
		b.custom_minimum_size = Vector2(50, 38)
		b.add_theme_stylebox_override("normal", UI.box(Color(c), UI.GOLD if look[key] == c else Color("0d1020"), 3, 6, 4))
		b.add_theme_stylebox_override("hover", UI.box(Color(c), Color.WHITE, 3, 6, 4))
		b.add_theme_stylebox_override("pressed", UI.box(Color(c), Color.WHITE, 3, 6, 4))
		h.add_child(b)
	page.add_child(h)


func _show_look() -> void:
	UI.clear(page)
	_look_page()
	_refresh_model()


func _toggle(row: HBoxContainer, text: String, on: bool, act: Callable) -> void:
	var b := UI.button(text, act)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	row.add_child(b)


func _look_page() -> void:
	_heading("Name")
	var h := UI.hbox(8)
	var e := LineEdit.new()
	e.text = pick.name
	e.max_length = 20
	e.custom_minimum_size = Vector2(360, 42)
	e.text_changed.connect(func(t: String): pick.name = t.strip_edges() if t.strip_edges() != "" else "The Clerk")
	h.add_child(e)
	h.add_child(UI.button("Suggest one", func(): pick.name = NAMES.pick_random(); e.text = pick.name))
	page.add_child(h)
	_swatches("Skin", Rig.SKINS, "skin")
	_heading("Hair")
	var s := UI.hbox(8)
	for id in HAIR:
		_toggle(s, HAIR[id], look.hair_style == id, func(): look.hair_style = id; _show_look())
	page.add_child(s)
	_swatches("Hair color", Rig.HAIRS, "hair")
	_swatches("Suit", Rig.SUITS, "suit")
	_heading("Details")
	var d := UI.hbox(8)
	_toggle(d, "Glasses", look.glasses, func(): look.glasses = not look.glasses; _show_look())
	_toggle(d, "Beard", look.beard, func(): look.beard = not look.beard; _show_look())
	for b in [["Slim", 0.92], ["Average", 1.0], ["Broad", 1.18]]:
		_toggle(d, b[0], look.build == b[1], func(): look.build = b[1]; _show_look())
	page.add_child(d)


func _cards(list: Dictionary, key: String, body: Callable) -> void:
	for id in list:
		var b := UI.button("", func(): pick[key] = id; _show())
		b.custom_minimum_size = Vector2(670, 0)
		if pick[key] == id:
			b.add_theme_stylebox_override("normal", UI.box(Color("2a3862"), UI.GOLD, 2, 6, 10))
		var t := UI.rich(body.call(list[id]), 17)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		b.add_child(t)
		b.custom_minimum_size.y = 148 if key == "class" else 92
		page.add_child(b)


func _class_page() -> void:
	var list := {}
	for id in Content.data.classes:
		if Content.data.classes[id].get("playable", false): list[id] = Content.data.classes[id]
	_cards(list, "class", func(c: Dictionary):
		var bonus := []
		for a in c.bonus: bonus.append("+%d %s" % [int(c.bonus[a]), Content.data.attributes[a].name])
		var s: Dictionary = Content.skill(c.start[0])
		return "[color=#ffc65a][b]%s[/b][/color]   [color=#8fe08a]%s[/color]   [color=#95a2c0]%d health[/color]\n%s\n[color=#95a2c0]Starts with[/color] [b]%s[/b]: %s\n[color=#95a2c0]Showstopper:[/color] [b]%s[/b]" % [c.name, ", ".join(bonus), int(c.hp), c.blurb, s.name, s.desc, Content.skill(c.showstopper).name])


func _background_page() -> void:
	_cards(Content.data.backgrounds, "background", func(b: Dictionary): return "[color=#ffc65a][b]%s[/b][/color]\n%s\n[color=#8fe08a]%s[/color]" % [b.name, b.blurb, b.perk])


func _dice_page() -> void:
	var c: Dictionary = Content.cls(pick["class"])
	page.add_child(UI.rich("Two dice for each attribute. 4 or less gives 0, 5 or 6 gives 1, 7 or 8 gives 2, 9 or 10 gives 3, and 11 or 12 gives 4. Your class and background add to that.", 16, 670))
	var left := UI.label("", 18, UI.GOLD, UI.BOLD)

	rows = {"left": left}
	for a in Rules.ATTRS:
		var h := UI.hbox(12)
		var n := UI.label(Content.data.attributes[a].name, 20, UI.TEXT, UI.BOLD)
		n.custom_minimum_size.x = 74
		h.add_child(n)
		var dice := [D6.new(), D6.new()]
		for d in dice: h.add_child(d)
		var sum := UI.rich("", 18, 262)
		sum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sum)
		var b := UI.button("Reroll", func(): _reroll(a))
		h.add_child(b)
		var tip := UI.label(Content.data.attributes[a].desc, 13, UI.DIM)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size.x = 150
		h.add_child(tip)
		page.add_child(h)
		rows[a] = {"dice": dice, "sum": sum, "button": b, "bonus": int(c.bonus.get(a, 0)), "bg": 1 if Content.data.backgrounds[pick.background].attr == a else 0}
	page.add_child(left)
	var d := UI.hbox(8)
	d.add_child(UI.label("Difficulty", 18))
	_toggle(d, "Story: enemies hit less often", pick.difficulty == "story", func(): pick.difficulty = "story"; _difficulty(d))
	_toggle(d, "Tactical: the intended fight", pick.difficulty == "tactical", func(): pick.difficulty = "tactical"; _difficulty(d))
	page.add_child(d)
	if pick.attrs.is_empty():
		_roll_all()
	else:
		for a in Rules.ATTRS:
			for i in 2: rows[a].dice[i].value = pick.attrs[a][i]
		_sums()


func _difficulty(row: HBoxContainer) -> void:
	row.get_child(1).set_pressed_no_signal(pick.difficulty == "story")
	row.get_child(2).set_pressed_no_signal(pick.difficulty == "tactical")


func _roll_all() -> void:
	rolling = true
	next.disabled = true
	_sums()
	for a in Rules.ATTRS:
		if not is_inside_tree() or step != 3: return
		pick.attrs[a] = [Game.rng.randi_range(1, 6), Game.rng.randi_range(1, 6)]
		Sfx.play("dice", randf_range(0.9, 1.1), 0.6)
		rows[a].dice[0].roll(pick.attrs[a][0], 0.35)
		await rows[a].dice[1].roll(pick.attrs[a][1], 0.42)
		if step != 3: return
		Sfx.play("dice_land", 1, 0.6)
		_sums()
	rolling = false
	next.disabled = false
	_sums()
	next.grab_focus()


func _reroll(a: String) -> void:
	if rolling or rerolls < 1: return
	rolling = true
	rerolls -= 1
	Sfx.play("dice")
	pick.attrs[a] = [Game.rng.randi_range(1, 6), Game.rng.randi_range(1, 6)]
	_sums()
	rows[a].dice[0].roll(pick.attrs[a][0], 0.45)
	await rows[a].dice[1].roll(pick.attrs[a][1], 0.55)
	Sfx.play("dice_land")
	rolling = false
	if step == 3: _sums()


func _sums() -> void:
	rows.left.text = "Rerolls left: %d" % rerolls
	for a in Rules.ATTRS:
		var r: Dictionary = rows[a]
		r.button.disabled = rolling or rerolls < 1
		if not pick.attrs.has(a):
			r.sum.text = ""
			continue
		var t: int = pick.attrs[a][0] + pick.attrs[a][1]
		var v := Rules.attribute_from_dice(t)
		var s := "%d gives %d" % [t, v]
		if r.bonus: s += "  [color=#8fe08a]+%d class[/color]" % r.bonus
		if r.bg: s += "  [color=#8fe0d8]+1 past[/color]"
		r.sum.text = "%s  =  [color=#ffc65a][b]%d[/b][/color]" % [s, v + r.bonus + r.bg]
