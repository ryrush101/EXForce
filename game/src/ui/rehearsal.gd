class_name RehearsalScreen
extends Control
## Replay any fight for a better review.

var main: Main


func _init(m: Main) -> void:
	main = m
	var dim := ColorRect.new()
	dim.color = Color("060812d8")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := UI.vbox(9)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(UI.panel(v))
	add_child(c)
	v.add_child(UI.title("Rehearsal", 34))
	v.add_child(UI.label("Fight it again for credits and a better review. No experience, no loot, no shame.", 17, UI.DIM))
	for id in Content.data.encounters:
		var e: Dictionary = Content.data.encounters[id]
		var names: Array = e.enemies.map(func(x): return Content.enemy(x).name)
		var b := UI.button(", ".join(names), func(): _go(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 620
		v.add_child(b)
	var leave := UI.button("Leave", main.close)
	v.add_child(leave)
	UI.focus(leave)


func _go(id: String) -> void:
	main.close()
	Game.heal_all()
	await main.fight(id, false, true)
	Game.heal_all()
	main.freeze(false)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		main.close()
