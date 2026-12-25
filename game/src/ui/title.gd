class_name TitleScreen
extends Control
## An empty stage, one spotlight, and a clipboard waiting for somebody to pick it up.

var main: Main
var lamp := Machines.new("ottoline")
var spot := SpotLight3D.new()
var cam := Camera3D.new()
var _t := 0.0
var menu := UI.vbox(8)


func _init(m: Main) -> void:
	main = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dress_stage()
	var logo := UI.label("Acting Captain", 92, UI.GOLD, UI.MARQUEE)
	logo.add_theme_constant_override("outline_size", 18)
	logo.add_theme_color_override("font_outline_color", Color("1a0a12"))
	logo.position = Vector2(72, 74)
	add_child(logo)
	var sub := UI.label("Episode One: Opening Night", 26, Color("e6ebf7"), UI.BODY)
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color("1a0a12"))
	sub.position = Vector2(80, 184)
	add_child(sub)
	menu.position = Vector2(80, 300)
	add_child(menu)
	_main_menu()
	var foot := UI.label("Version %s" % ProjectSettings.get_setting("application/config/version"), 14, UI.DIM)
	foot.position = Vector2(80, 688)
	add_child(foot)


func _button(text: String, act: Callable) -> Button:
	var b := UI.button(text, act)
	b.custom_minimum_size = Vector2(300, 48)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 22)
	menu.add_child(b)
	return b


func _main_menu() -> void:
	UI.clear(menu)
	var first: Button
	if Game.has_save():
		first = _button("Continue", _once(main.continue_game))
	var n := _button("New game", func(): _confirm() if Game.has_save() else _once(main.new_game).call())
	if first == null: first = n
	_button("Settings", _settings)
	if not OS.has_feature("web"):
		_button("Quit", func(): get_tree().quit())
	UI.focus(first)


func _once(c: Callable) -> Callable:
	return func():
		for b in menu.get_children(): if b is Button: b.disabled = true
		c.call()


func _confirm() -> void:
	UI.clear(menu)
	menu.add_child(UI.label("A new game replaces your current save.", 20))
	_button("Start over", _once(main.new_game))
	UI.focus(_button("Go back", _main_menu))


func _settings() -> void:
	UI.clear(menu)
	menu.add_child(UI.panel(SettingsPanel.new(false)))
	UI.focus(_button("Back", _main_menu))


func _dress_stage() -> void:
	var w := Node3D.new()
	add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("07060c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a4a80")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.03
		env.volumetric_fog_albedo = Color("c8b8d8")
		env.ssr_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	for i in 26:
		var tone := Color("6b4228").darkened(fmod(i * 0.37, 0.3))
		Kit.add(w, Kit.box(0.48, 0.1, 9, 0.02), Kit.mat(tone, {"gloss": 0.6, "outline": false, "grime": 0.25}), Vector3((i - 13) * 0.5, -0.1, -1))
	# Curtains: a row of fat velvet folds, drawn back to either side.
	var velvet := Kit.mat(Color("7a1a2c"), {"gloss": 0.15, "outline": false, "rim": 0.5})
	for s in [-1, 1]:
		for i in 9:
			var x: float = s * (6.4 - i * 0.36)
			Kit.add(w, Kit.loft([[0.0, 0.26, 0.2], [2.0, 0.2, 0.17], [3.4 - i * 0.12, 0.17, 0.15], [6.5, 0.27, 0.2]], 10), velvet, Vector3(x, 0, -2.4 + 0.14 * (i % 2)), Vector3(0, 0, s * (i * 0.9)))
	for i in 30:
		Kit.add(w, Kit.loft([[0.0, 0.04, 0.05], [0.25, 0.26, 0.16], [1.0, 0.25, 0.17]], 10), velvet, Vector3((i - 15) * 0.45, 4.1 + 0.25 * absf(sin(i * 0.35)), -2.0))
	Kit.add(w, Kit.box(16, 7, 0.1), Kit.mat(Color("191528"), {"outline": false}), Vector3(0, 3, -4.4))
	for i in 11:
		var x := (i - 5) * 0.95
		Kit.add(w, Kit.loft([[0, 0.12, 0.09], [0.1, 0.15, 0.1], [0.16, 0.08, 0.06]], 10), Kit.mat(Color("b08a3a"), {"gloss": 0.8}), Vector3(x, 0, 1.9))
		Kit.add(w, Kit.ball(0.05), Kit.glow(Color("ffd890"), 1.6), Vector3(x, 0.14, 1.84))
	var stool := Props.build("chair")
	stool.position = Vector3(1.6, 0, 0)
	stool.rotation_degrees.y = -14
	w.add_child(stool)
	var board := Kit.node(w, Vector3(1.6, 0.66, 0.16), Vector3(-68, 12, 0))
	Kit.add(board, Kit.box(0.42, 0.56, 0.03, 0.03), Kit.mat(Color("8a5a34")))
	Kit.add(board, Kit.box(0.35, 0.46, 0.02, 0.02), Kit.mat(Color("f4efe0"), {"outline": false}), Vector3(0, -0.02, 0.022))
	Kit.add(board, Kit.box(0.16, 0.06, 0.05, 0.02), Kit.mat(Color("b8c0cc"), {"gloss": 0.9}), Vector3(0, 0.25, 0.03))
	for i in 5:
		Kit.add(board, Kit.box(0.26 - 0.05 * (i % 3), 0.014, 0.005, 0.0), Kit.mat(Color("5a6078"), {"outline": false}), Vector3(-0.02, 0.13 - i * 0.07, 0.035))
	lamp.position = Vector3(3.7, 1.5, 0.6)
	lamp.scale = Vector3.ONE * 1.25
	w.add_child(lamp)
	spot.position = Vector3(2.9, 5.6, 2.6)
	w.add_child(spot)
	spot.look_at_from_position(spot.position, Vector3(1.6, 0.2, 0))
	spot.spot_range = 12
	spot.spot_angle = 14
	spot.spot_attenuation = 0.4
	spot.light_color = Color("ffeec0")
	spot.light_energy = 7
	spot.light_volumetric_fog_energy = 3.5
	spot.shadow_enabled = true
	for d in [[Vector3(-4, 3, 2), Color("5f6fff"), 2.4], [Vector3(5, 2, 2), Color("ff6a5a"), 2.0]]:
		var o := OmniLight3D.new()
		o.position = d[0]
		o.light_color = d[1]
		o.light_energy = d[2]
		o.omni_range = 8
		w.add_child(o)
	cam.fov = 42
	cam.position = Vector3(0.2, 1.7, 6.6)
	w.add_child(cam)


func _ready() -> void:
	cam.current = true


func _process(delta: float) -> void:
	_t += delta
	cam.position.x = 0.2 + sin(_t * 0.22) * 0.25
	cam.look_at(Vector3(0.1, 1.75, 0))
	lamp.position.y = 1.5 + sin(_t * 1.1) * 0.08
	lamp.look_at(Vector3(1.6, 1.2 + sin(_t * 0.5) * 0.2, 0.3 + 1.4 * maxf(0, sin(_t * 0.31))), Vector3.UP, true)
