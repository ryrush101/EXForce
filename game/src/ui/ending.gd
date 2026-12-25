class_name EndingScreen
extends Control
## The closing notice for the episode.


func _init(main: Main) -> void:
	var bg := ColorRect.new()
	bg.color = Color("08070f")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var glow := TextureRect.new()
	glow.texture = LightMap.blob()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.modulate = Color("ffcf7a60")
	glow.position = Vector2(190, -260)
	glow.size = Vector2(900, 900)
	add_child(glow)
	var v := UI.vbox(14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(v)
	add_child(c)
	var stars: Array = Game.s.stars
	var avg := 0.0
	for x in stars: avg += float(x) / stars.size()
	var parts := [UI.label("Opening Night", 72, UI.GOLD, UI.MARQUEE),
		UI.label("%s, Acting Captain of the Understudy" % Game.hero().name, 26, UI.TEXT, UI.BOLD),
		UI.label("Average review: %.1f of 5        Discoveries: %d of %d        Time: %d minutes" % [avg, Game.s.log.size(), Content.data.log.size(), int(float(Game.s.playtime) / 60)], 18, UI.DIM),
		UI.rich("[center]“%s”\n[color=#95a2c0]Ottoline[/color][/center]" % ("A star is born, and it knows where the clipboards are." if avg >= 3.5 else "Rough, under-rehearsed and entirely alive. I've seen careers start on less."), 22, 760),
		UI.rich("[center][color=#c8d0e4]The tides are going out, and somebody is letting them.\nEpisode Two is still being written. The ship, the planets and the rehearsal console are open until then.[/color][/center]", 19, 760)]
	for p in parts:
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(p)
	var b := UI.button("Stay aboard", main.close)
	b.custom_minimum_size = Vector2(220, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	var t := create_tween()
	for p in parts + [b]:
		p.modulate.a = 0
		t.tween_property(p, "modulate:a", 1.0, 0.7)
	t.tween_callback(func(): b.grab_focus())
	Sfx.play("applause")
	Sfx.play_music("title")
	main.autosave()
