class_name BuildScreen
extends Control
## Choose what the empty bay becomes.

var main: Main


func _init(m: Main) -> void:
	main = m
	var dim := ColorRect.new()
	dim.color = Color("060812d8")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := UI.vbox(16)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(UI.panel(v))
	add_child(c)
	v.add_child(UI.title("Build a room", 36))
	v.add_child(UI.label("The Understudy has space for one. Choose carefully, or at least quickly.", 18, UI.DIM))
	var h := UI.hbox(18)
	v.add_child(h)
	var focus: Button = null
	for id in Content.data.rooms:
		var r: Dictionary = Content.data.rooms[id]
		var card := UI.vbox(10)
		card.custom_minimum_size = Vector2(430, 330)
		card.add_child(UI.label(r.name, 28, Color(r.color), UI.MARQUEE))
		card.add_child(UI.rich(r.blurb, 18, 420))
		card.add_child(UI.rich("[color=#8fe08a]%s[/color]" % r.effect, 18, 420))
		var ok := true
		for mat in r.cost:
			var have := int(Game.s.materials.get(mat, 0))
			var need := int(r.cost[mat])
			ok = ok and have >= need
			card.add_child(UI.label("%s   %d of %d" % [Content.data.materials[mat].name, have, need], 18, UI.GOOD if have >= need else UI.BAD, UI.BOLD))
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(gap)
		var b := UI.button("Build it" if ok else "Mine more materials", func(): _build(id))
		b.disabled = not ok
		card.add_child(b)
		if ok and focus == null: focus = b
		h.add_child(UI.panel(card, Color("182040"), Color(r.color).darkened(0.4)))
	var leave := UI.button("Not yet", main.close)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(leave)
	UI.focus(focus if focus else leave)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		main.close()


func _build(id: String) -> void:
	if Game.s.rooms.has(id): return
	process_mode = Node.PROCESS_MODE_DISABLED
	main.build_room(id)
