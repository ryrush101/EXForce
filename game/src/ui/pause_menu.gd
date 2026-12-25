class_name PauseMenu
extends Control
## Party, bag, quests, logbook and settings, one tab each.

const TABS := {"party": "Party", "bag": "Bag and cargo", "quests": "Quests", "log": "Logbook", "system": "System"}
const SLOTS := {"weapon": "Weapon", "armor": "Armor", "gadget": "Gadget", "charm": "Charm"}
var main: Main
var tab: String
var who := "hero"
var tabs := UI.hbox(8)
var body := MarginContainer.new()
var info := UI.rich("", 17, 0)


func _init(m: Main, t: String) -> void:
	main = m
	tab = t
	var dim := ColorRect.new()
	dim.color = Color("060812d8")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	tabs.position = Vector2(50, 28)
	add_child(tabs)
	var p := UI.panel(body)
	p.position = Vector2(50, 86)
	p.custom_minimum_size = Vector2(1180, 580)
	add_child(p)
	var k := UI.label("Esc to close", 15, UI.DIM)
	k.position = Vector2(50, 682)
	add_child(k)


func _ready() -> void:
	Sfx.play("confirm")
	_show()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_TAB):
		get_viewport().set_input_as_handled()
		Sfx.play("cancel")
		main.close()


func _show() -> void:
	UI.clear(tabs)
	for id in TABS:
		var b := UI.button(TABS[id], func(): tab = id; _show())
		b.custom_minimum_size = Vector2(150, 42)
		if id == tab: b.add_theme_stylebox_override("normal", UI.box(Color("3a4a80"), UI.GOLD, 2, 5, 8))
		if id == "party" and Game.party().any(func(u): return u.points > 0): b.text += "  +"
		tabs.add_child(b)
	UI.clear(body)
	if info.get_parent(): info.get_parent().remove_child(info)
	info.text = ""
	call("_" + tab)


func _scroll(child: Control, w: float, h := 540.0) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(w, h)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


func _tip(b: Control, text: String) -> void:
	b.focus_entered.connect(func(): info.text = text)
	b.mouse_entered.connect(func(): info.text = text)


static func item_text(id: String) -> String:
	var it: Dictionary = Content.item(id)
	var t := "[color=#%s][b]%s[/b][/color]" % [Game.rarity_color(id).to_html(false), it.name]
	if it.has("rarity"): t += "  [color=#95a2c0]%s[/color]" % Content.data.rarities[int(it.rarity)].name
	if it.slot == "weapon": t += "\n%s %s, %s" % [it.dice, it.type, it.reach]
	return t + "\n[color=#c8d0e4]%s[/color]" % it.desc


# ---- Party

func _party() -> void:
	var u: Dictionary = Game.s.units[who]
	var h := UI.hbox(22)
	body.add_child(h)
	var left := UI.vbox(8)
	left.custom_minimum_size.x = 290
	h.add_child(left)
	for p in Game.party():
		var b := UI.button(p.name + ("   +%d" % p.points if p.points > 0 else ""), func(): who = p.id; _show())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if p.id == who: b.add_theme_stylebox_override("normal", UI.box(Color("3a4a80"), UI.GOLD, 2, 5, 8))
		left.add_child(b)
	var mv := ModelView.new(Vector2(290, 330), 5.2)
	mv.spin = 14
	var look: Dictionary = u.look.duplicate()
	mv.show_look(look)
	left.add_child(mv)
	var mid := UI.vbox(7)
	mid.custom_minimum_size.x = 390
	h.add_child(mid)
	var st := Rules.stats(u)
	var c: Dictionary = Content.cls(u["class"])
	mid.add_child(UI.title(u.name, 28))
	var nxt := "" if u.level >= Rules.MAX_LEVEL else "   %d of %d XP" % [Game.s.xp, Rules.XP_LEVELS[u.level + 1]]
	mid.add_child(UI.label("Level %d %s%s" % [u.level, c.name, nxt], 17, UI.DIM))
	mid.add_child(UI.bar(u.hp, st.hp, UI.GOOD, Vector2(380, 12)))
	mid.add_child(UI.rich("Health [b]%d / %d[/b]    Defense [b]%d[/b]    Speed [b]%d[/b]\nTo hit [b]%s[/b]    Damage [b]%s[/b]" % [u.hp, st.hp, st.def, st.speed, UI.signed(st.hit), UI.signed(st.damage)], 17, 380))
	var at := []
	for a in Rules.ATTRS: at.append("%s [b]%d[/b]" % [Content.data.attributes[a].name, int(u.attrs[a])])
	mid.add_child(UI.rich("[color=#c8d0e4]%s[/color]" % "    ".join(at), 16, 380))
	mid.add_child(UI.label("Equipment", 18, UI.GOLD, UI.BOLD))
	for slot in SLOTS:
		var id: String = u.equip[slot]
		var b := UI.button("%s:  %s" % [SLOTS[slot], Content.item(id).name if id != "" else "empty"], func(): _choose_gear(u, slot))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 380
		if id != "": b.add_theme_color_override("font_color", Game.rarity_color(id))
		_tip(b, item_text(id) if id != "" else "[color=#95a2c0]Nothing equipped here.[/color]")
		mid.add_child(b)
	var row := UI.button("Fights from the %s row (switch)" % u.row, func(): u.row = "back" if u.row == "front" else "front"; _show())
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tip(row, "[b]Rows[/b]\nBack row is +2 harder to hit, and melee attacks can't reach it while someone stands in front.")
	mid.add_child(row)
	var right := UI.vbox(7)
	right.custom_minimum_size.x = 420
	h.add_child(right)
	right.add_child(UI.label("Skills" + ("   %d to choose" % u.points if u.points > 0 else ""), 18, UI.GOLD, UI.BOLD))
	for id in Game.skill_tree(u):
		var s: Dictionary = Content.skill(id)
		var has: bool = u.skills.has(id)
		var low: bool = u.level < int(s.get("level", 1))
		var b := UI.button(("✓  " if has else ("+  " if u.points > 0 and not low else "    ")) + s.name + ("   (level %d)" % int(s.level) if low else ""), func(): if Game.learn(u, id): Sfx.play("level"); _show())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 410
		b.disabled = low
		if has: b.add_theme_color_override("font_color", UI.GOOD)
		var d := "[b]%s[/b]" % s.name
		if s.has("dice"): d += "   [color=#ffd98a]%s %s[/color]" % [s.dice, s.get("type", "")]
		if s.has("cost"): d += "   [color=#ffc65a]%s[/color]" % "●".repeat(int(s.cost))
		_tip(b, d + "\n[color=#c8d0e4]%s[/color]%s" % [s.desc, "" if has or u.points < 1 or low else "\n[color=#8fe08a]Press to learn this.[/color]"])
		right.add_child(b)
	info.custom_minimum_size = Vector2(410, 110)
	right.add_child(info)
	UI.focus(left.get_child(Game.s.party.find(who)))


func _choose_gear(u: Dictionary, slot: String) -> void:
	UI.clear(body)
	info.get_parent().remove_child(info)
	var v := UI.vbox(8)
	body.add_child(v)
	v.add_child(UI.title("%s for %s" % [SLOTS[slot], u.name], 26))
	var now: String = u.equip[slot]
	v.add_child(UI.label("Now: " + (Content.item(now).name if now != "" else "empty"), 17, UI.DIM))
	var first: Button = null
	for id in Game.s["items"]:
		if Content.item(id).slot != slot: continue
		var b := UI.button(Content.item(id).name, func(): Game.equip(u, id); Sfx.play("stamp"); _show())
		b.custom_minimum_size.x = 420
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.disabled = not Game.can_equip(u, id)
		b.add_theme_color_override("font_color", Game.rarity_color(id))
		_tip(b, item_text(id))
		v.add_child(b)
		if first == null and not b.disabled: first = b
	if first == null: v.add_child(UI.label("Nothing in the bag fits here yet.", 18))
	var back := UI.button("Back", _show)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(back)
	info.custom_minimum_size = Vector2(600, 100)
	v.add_child(info)
	UI.focus(first if first else back)


# ---- Bag

func _bag() -> void:
	var h := UI.hbox(30)
	body.add_child(h)
	var v := UI.vbox(6)
	h.add_child(_scroll(v, 520))
	v.add_child(UI.label("Bag", 20, UI.GOLD, UI.BOLD))
	var first: Button = null
	for id in Game.s["items"]:
		var it: Dictionary = Content.item(id)
		var use: bool = it.slot == "use" and it.kind == "heal"
		var b := UI.button("%s  x%d" % [it.name, int(Game.s["items"][id])], func(): if use: _use(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Game.rarity_color(id))
		_tip(b, item_text(id) + ("\n[color=#8fe08a]Press to use it now.[/color]" if use else ("\n[color=#95a2c0]Equip it from the Party tab.[/color]" if it.slot != "use" else "\n[color=#95a2c0]Use it in a fight.[/color]")))
		v.add_child(b)
		if first == null: first = b
	if first: UI.focus(first)
	else: v.add_child(UI.label("Empty. Even the lint is gone.", 18, UI.DIM))
	var r := UI.vbox(8)
	h.add_child(r)
	r.add_child(UI.label("Ship's cargo", 20, UI.GOLD, UI.BOLD))
	for id in Content.data.materials:
		var m: Dictionary = Content.data.materials[id]
		r.add_child(UI.rich("[color=#%s][b]%s[/b][/color]   %d\n[color=#95a2c0]%s[/color]" % [Color(m.color).to_html(false), m.name, int(Game.s.materials.get(id, 0)), m.desc], 17, 560))
	r.add_child(UI.label("Credits  %d        Mining drones  %d" % [Game.s.credits, Game.s.drones], 18))
	info.custom_minimum_size = Vector2(560, 130)
	r.add_child(info)


## Heals whoever is hurt worst.
func _use(id: String) -> void:
	var it: Dictionary = Content.item(id)
	var hurt := Game.party().filter(func(u): return u.hp < Rules.stats(u).hp)
	if hurt.is_empty():
		info.text = "Nobody is hurt."
		Sfx.play("cancel")
		return
	hurt.sort_custom(func(a, b): return a.hp / float(Rules.stats(a).hp) < b.hp / float(Rules.stats(b).hp))
	if it.target != "allies": hurt = hurt.slice(0, 1)
	var r := Rules.roll(it.dice, Game.rng)
	var n: int = r.total + int(it.get("bonus", 0))
	for u in hurt: u.hp = mini(u.hp + n, Rules.stats(u).hp)
	Game.take(id)
	Sfx.play("heal")
	_show()
	info.text = "%s: %s %s + %d heals [b]%d[/b] for %s." % [it.name, it.dice, str(r.rolls), int(it.get("bonus", 0)), n, ", ".join(hurt.map(func(u): return u.name))]


# ---- Quests and logbook

func _quests() -> void:
	var v := UI.vbox(12)
	body.add_child(_scroll(v, 1140))
	if Game.s.quests.is_empty(): v.add_child(UI.label("Nothing yet. Enjoy it.", 18, UI.DIM))
	for finished in [false, true]:
		for id in Game.s.quests:
			var q: Dictionary = Content.data.quests[id]
			if (int(Game.s.quests[id]) >= int(q.done)) != finished: continue
			v.add_child(UI.label(("✓  " if finished else "") + q.name, 22, UI.GOOD if finished else UI.GOLD, UI.BOLD))
			var l := UI.label(Hud.goal_text(id), 18)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)


func _log() -> void:
	var v := UI.vbox(12)
	body.add_child(_scroll(v, 1140))
	v.add_child(UI.label("%d of %d discoveries" % [Game.s.log.size(), Content.data.log.size()], 17, UI.DIM))
	for id in Game.s.log:
		v.add_child(UI.label(Content.data.log[id].name, 21, Color("d08bff"), UI.BOLD))
		var l := UI.label(Content.data.log[id].text, 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)


# ---- System

func _system() -> void:
	var v := UI.vbox(12)
	body.add_child(v)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(SettingsPanel.new(true))
	var resume := UI.button("Resume", main.close)
	v.add_child(resume)
	v.add_child(UI.button("Save", func(): main.autosave(); info.text = "Saved."))
	v.add_child(UI.button("Save and return to title", _leave))
	info.custom_minimum_size = Vector2(400, 30)
	v.add_child(info)
	UI.focus(resume)


func _leave() -> void:
	main.autosave()
	await main.fade(1.0)
	main.show_title()
