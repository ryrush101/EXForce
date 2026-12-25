class_name Hud
extends Control
## Area name, current goals, party health and small pop-up notes.

var main: Main
var area := UI.label("", 34, UI.GOLD, UI.MARQUEE)
var goals := UI.vbox(6)
var goal_panel: PanelContainer
var people := UI.hbox(8)
var toasts := UI.vbox(6)
var keys := UI.label("Tab party    J quests    Esc menu", 14, UI.DIM)
var disk := UI.label("Saved", 14, UI.DIM)
var _dirty := true


func _init(m: Main) -> void:
	main = m
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_theme_constant_override("outline_size", 10)
	area.add_theme_color_override("font_outline_color", UI.INK)
	area.position = Vector2(26, 18)
	area.modulate.a = 0
	add_child(area)
	goal_panel = UI.panel(goals, Color("0d1122c8"), Color("2b3859"))
	add_child(goal_panel)
	add_child(people)
	people.position = Vector2(20, 640)
	add_child(toasts)
	toasts.position = Vector2(24, 76)
	for l in [keys, disk]:
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", UI.INK)
		add_child(l)
	keys.position = Vector2(1052, 692)
	disk.position = Vector2(988, 692)
	disk.modulate.a = 0
	Game.toast.connect(note)
	Game.changed.connect(func(): _dirty = true)


func arrive(title: String) -> void:
	area.text = title
	var t := create_tween()
	t.tween_property(area, "modulate:a", 1.0, 0.6)
	t.tween_interval(3.0)
	t.tween_property(area, "modulate:a", 0.0, 0.9)
	_dirty = true


func saved() -> void:
	var t := create_tween()
	t.tween_property(disk, "modulate:a", 1.0, 0.2)
	t.tween_interval(1.0)
	t.tween_property(disk, "modulate:a", 0.0, 0.5)


func note(text: String, color: Color) -> void:
	var l := UI.label(text, 18, color, UI.BOLD)
	var p := UI.panel(l, Color("0d1122e8"), color.darkened(0.45))
	p.add_theme_stylebox_override("panel", UI.box(Color("0d1122e8"), color.darkened(0.45), 1, 5, 8))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	toasts.add_child(p)
	if toasts.get_child_count() > 6:
		toasts.get_child(0).queue_free()
	p.modulate.a = 0
	var t := p.create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.15)
	t.tween_interval(3.4)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(p.queue_free)


func _process(_d: float) -> void:
	people.visible = not main.dialogue.visible
	var low: bool = main.space != null and main.space.orbit != null
	toasts.position.y = 160.0 if low else 76.0
	area.visible = not low
	keys.visible = not main.dialogue.visible
	if _dirty and visible:
		_dirty = false
		refresh()


## The current goal, with a count of what has been gathered so far where that helps.
static func goal_text(id: String) -> String:
	var q: Dictionary = Content.data.quests[id]
	var stage := int(Game.s.quests[id])
	var text: String = q.stages[str(stage)]
	if id == "survey" and stage == 2:
		var n := 0
		for p in Game.s.planets.values(): n += 1 if p.get("scanned", false) else 0
		text += " (%d of 3)" % n
	if id == "room" and stage < 3:
		var m: Dictionary = Game.s.materials
		text += "  Ferrite %d/8, Emberglass %d/3 or Coldsalt %d/3" % [int(m.get("ferrite", 0)), int(m.get("emberglass", 0)), int(m.get("coldsalt", 0))]
	return text


func refresh() -> void:
	UI.clear(goals)
	for id in Game.s.quests:
		if int(Game.s.quests[id]) < int(Content.data.quests[id].done):
			goals.add_child(UI.label(Content.data.quests[id].name, 16, UI.GOLD, UI.BOLD))
			var l := UI.label(goal_text(id), 15, UI.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 280
			goals.add_child(l)
	goal_panel.visible = goals.get_child_count() > 0
	goal_panel.reset_size()
	goal_panel.position = Vector2(1260 - goal_panel.get_combined_minimum_size().x, 18)
	UI.clear(people)
	if Game.hero().is_empty():
		return
	for u in Game.party():
		var top: int = Rules.stats(u).hp
		var v := UI.vbox(3)
		var n := UI.label(str(u.name).get_slice(" ", 0) + ("  +" if u.points > 0 else ""), 15, UI.GOLD if u.points > 0 else UI.TEXT, UI.BOLD)
		v.add_child(n)
		v.add_child(UI.bar(u.hp, top, UI.GOOD if u.hp > top * 0.4 else UI.BAD, Vector2(104, 8)))
		var p := UI.panel(v)
		p.add_theme_stylebox_override("panel", UI.box(Color("0d1122d0"), Color("2b3859"), 1, 5, 7))
		people.add_child(p)
