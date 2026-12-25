class_name DefeatScreen
extends Control
## Losing is a missed cue, not the end. Try again, ease off, or load.

signal done(pick: String)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color("0a0408d0")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := UI.vbox(12)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := UI.panel(v, Color("170d18f8"), UI.BAD)
	p.custom_minimum_size.x = 620
	c.add_child(p)
	add_child(c)
	v.add_child(UI.label("Curtain!", 46, UI.BAD, UI.MARQUEE))
	v.add_child(UI.rich("[color=#ffd98a]“Stop, stop. House lights. That was a rehearsal. We are *all* going to agree that was a rehearsal.”[/color]  Ottoline".replace("*", ""), 20, 590))
	var first := UI.button("Try again, fully healed", func(): done.emit("retry"))
	v.add_child(first)
	if Game.s.difficulty != "story":
		v.add_child(UI.button("Try again in Story mode (enemies hit less often)", func(): done.emit("story")))
	if Game.has_save():
		v.add_child(UI.button("Load the last save", func(): done.emit("load")))
	UI.focus(first)
	Sfx.play("fumble")
