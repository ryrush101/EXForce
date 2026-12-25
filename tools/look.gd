extends SceneTree
# Renders a line-up of characters to check the models.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var w := Node3D.new(); root.add_child(w)
	var e := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("1a2233"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a6a90"); env.ambient_light_energy = 0.5; env.glow_enabled = true; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.environment = env; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 35, 0); l.light_color = Color("fff0d8"); l.light_energy = 1.5; l.shadow_enabled = true; w.add_child(l)
	Kit.add(w, Kit.box(14, 0.1, 8), Kit.mat(Color("38404c"), {"outline": false}), Vector3(0, -0.05, 0))
	var looks = [{"weapon": "hammer", "hair_style": "short"}, {"weapon": "rifle", "suit": "8a4a3a", "hair_style": "bun", "skin": Rig.SKINS[3], "hair": "2a2028"}, {"weapon": "arc", "suit": "4f7a55", "hair_style": "locs", "skin": Rig.SKINS[4], "goggles": true},
		{"weapon": "beaker", "coat": true, "armor": false, "hair_style": "wild", "hair": "a8602c", "glasses": true}, {"weapon": "maul", "build": 1.3, "height": 1.08, "beard": true, "hair_style": "buzz", "skin": Rig.SKINS[4]}]
	var x := -4.2
	var rigs := []
	for k in looks:
		var r := Rig.new(k); r.position.x = x; x += 1.1; w.add_child(r); rigs.append(r)
	for k in ["drone", "bailiff", "squall", "adjudicator", "ottoline"]:
		var r := Machines.new(k); r.position = Vector3(x + 0.2, 0, -0.3); x += 1.25; w.add_child(r)
	var c := Camera3D.new(); c.position = Vector3(0.7, 1.7, 7.4); c.rotation_degrees = Vector3(-5, 0, 0); c.fov = 42; w.add_child(c); c.current = true
	for i in 6: await process_frame
	root.get_texture().get_image().save_png("/tmp/look1.png")
	c.position = Vector3(-3.1, 1.5, 2.7); rigs[0].play("swing", true); rigs[1].play("shoot", true); rigs[2].play("cast", true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500: await process_frame
	root.get_texture().get_image().save_png("/tmp/look2.png")
	quit()
