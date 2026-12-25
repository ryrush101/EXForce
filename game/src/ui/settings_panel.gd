class_name SettingsPanel
extends VBoxContainer
## Volume, dice speed, difficulty and window options. in_game adds the ones stored in the save.


func _init(in_game: bool) -> void:
	add_theme_constant_override("separation", 10)
	_slider("Music", Sfx.music_volume, func(v): Sfx.music_volume = v; Sfx.store())
	_slider("Effects", Sfx.sound_volume, func(v): Sfx.sound_volume = v; Sfx.store(); Sfx.play("blip"))
	if in_game:
		_pick("Difficulty", ["Story", "Tactical"], ["story", "tactical"], Game.s.difficulty, func(v): Game.s.difficulty = v)
		_pick("Dice rolls", ["Full", "Fast", "Instant"], ["full", "fast", "instant"], Game.s.dice, func(v): Game.s.dice = v)
	if not OS.has_feature("web"):
		_pick("3D effects", ["Full", "Light"], ["full", "light"], "full" if Settings.get_value("fancy", true) else "light", func(v): Settings.set_value("fancy", v == "full"))
		var b := UI.button("Full screen (F11)", Settings.toggle_fullscreen)
		add_child(b)


func _row(text: String) -> HBoxContainer:
	var h := UI.hbox(12)
	var l := UI.label(text, 18)
	l.custom_minimum_size.x = 120
	h.add_child(l)
	add_child(h)
	return h


func _slider(text: String, value: float, act: Callable) -> void:
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(240, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(act)
	_row(text).add_child(s)


func _pick(text: String, names: Array, values: Array, now: String, act: Callable) -> void:
	var h := _row(text)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := UI.button(names[i], func(): act.call(values[i]))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = values[i] == now
		h.add_child(b)
