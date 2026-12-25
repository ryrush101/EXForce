class_name DialogueBox
extends Control
## Plays conversations from dialogue.json: lines, choices, dice checks and commands.

signal line_done
var main: Node
var portrait := Portrait.new()
var name_label := UI.label("", 21, UI.GOLD, UI.BOLD)
var body := UI.rich("", 21, 780)
var choices := UI.vbox(6)
var hint := UI.label("Space", 14, UI.DIM)
var box: PanelContainer
var active := false
var _typing := false
var _skip := false
var _frame: PanelContainer


func _init(m: Node) -> void:
	main = m
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(6)
	v.add_child(name_label)
	v.add_child(body)
	v.add_child(choices)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(hint)
	body.custom_minimum_size.y = 84
	_frame = UI.panel(portrait, Color("1a2140f5"), UI.EDGE)
	var h := UI.hbox(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(_frame)
	_frame.size_flags_vertical = Control.SIZE_SHRINK_END
	box = UI.panel(v, Color("10152af5"), UI.EDGE)
	box.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(box)
	add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 18)
	h.grow_vertical = Control.GROW_DIRECTION_BEGIN
	visible = false


func _unhandled_input(e: InputEvent) -> void:
	if not visible or choices.get_child_count() > 0:
		return
	if e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		if _typing:
			_skip = true
		else:
			line_done.emit()


func run(id: String) -> void:
	if active:
		return
	active = true
	var at := id
	while at != "":
		at = await _play(at)
	visible = false
	active = false


func _play(id: String) -> String:
	if not Content.has("dialogue", id):
		push_error("Missing dialogue: " + id)
		return ""
	for step: Dictionary in Content.data.dialogue[id]:
		if step.has("if") and not step.has("t") and not step.has("choices") and not step.has("do"):
			if Game.test(step["if"]):
				return step.goto
			continue
		if step.has("if") and not Game.test(step["if"]):
			continue
		if step.has("t"):
			await _say(step.get("s", "narrator"), step.t)
		if step.has("do"):
			for cmd in step["do"]:
				if not cmd[0] in ["flag", "item", "take", "quest", "xp", "sound", "log"]:
					visible = false
				await main.command(cmd)
		if step.has("choices"):
			return await _choose(step.choices)
		if step.has("goto"):
			return step.goto
	return ""


func _say(who: String, text: String) -> void:
	visible = true
	UI.clear(choices)
	var sp: Dictionary = Content.data.speakers.get(who, {})
	name_label.text = Game.hero().get("name", "You") if who == "hero" else sp.get("name", "")
	name_label.visible = name_label.text != ""
	name_label.add_theme_color_override("font_color", Color(sp.get("color", "ffffff")))
	_frame.visible = portrait.show_speaker(who)
	body.text = UI.emphasis(text) if who != "narrator" else "[color=#b8c4dc]%s[/color]" % UI.emphasis(text)
	body.visible_characters = 0
	hint.text = ""
	_typing = true
	_skip = false
	portrait.set_talking(true)
	var n := body.get_total_character_count()
	var voice: float = sp.get("voice", 1.0)
	var shown := 0.0
	while shown < n and not _skip:
		await get_tree().process_frame
		var before := int(shown)
		shown += get_process_delta_time() * 62.0
		body.visible_characters = int(shown)
		if voice > 0 and int(shown) / 4 != before / 4:
			Sfx.play("talk", voice * randf_range(0.92, 1.1), 0.35)
	body.visible_characters = -1
	portrait.set_talking(false)
	_typing = false
	hint.text = "Space or click"
	await line_done


func _choose(list: Array) -> String:
	visible = true
	hint.text = ""
	UI.clear(choices)
	var picked := []
	for c: Dictionary in list:
		if c.has("if") and not Game.test(c["if"]):
			continue
		var text: String = c.t
		if c.has("check"):
			var u := Game.best_for(c.check.attr)
			var mods := Game.check_mods(u, c.check.attr)
			text += "   [%s, %d%%]" % [Content.data.attributes[c.check.attr].name, Rules.chance(Rules.sum(mods), int(c.check.dc))]
		var b := UI.button(text, func(): picked.append(c))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choices.add_child(b)
	await get_tree().process_frame
	if choices.get_child_count() > 0:
		choices.get_child(0).grab_focus()
	while picked.is_empty():
		await get_tree().process_frame
	UI.clear(choices)
	var c: Dictionary = picked[0]
	if c.has("do"):
		for cmd in c["do"]:
			await main.command(cmd)
	if c.has("check"):
		var u := Game.best_for(c.check.attr)
		var r := Rules.check(Game.check_mods(u, c.check.attr), int(c.check.dc), Game.rng)
		visible = false
		await main.show_check("%s: %s" % [u.name, c.check.label], r)
		return c["pass"] if r.success else c.fail
	return c.get("goto", "")
