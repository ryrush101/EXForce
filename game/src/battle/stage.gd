class_name Stage
extends Node3D
## The 3D set a fight happens on: ground, scenery, weather, lights and the camera crew.

const SETS := {
	"moor": {"sky": "16262c", "fog": "4f7a78", "density": 0.035, "ambient": "4f7a80", "key": "c8f0e0", "key_e": 0.9, "floor": "2f4a3c", "rims": ["5fe0b0", "6f9fff"], "wet": 0.12},
	"vault": {"sky": "0d0a18", "fog": "3a2c60", "density": 0.03, "ambient": "4a3f78", "key": "c8b0ff", "key_e": 0.75, "floor": "2c2944", "rims": ["b06aff", "4fb0ff"], "wet": 0.2},
	"hold": {"sky": "0c1018", "fog": "3a3a4a", "density": 0.02, "ambient": "4a5672", "key": "ffe0b8", "key_e": 0.95, "floor": "3a4048", "rims": ["ff8a4a", "5fa8ff"], "wet": 0.3}}
var cam := Camera3D.new()
var spot := SpotLight3D.new()
var key := DirectionalLight3D.new()
var env := Environment.new()
var lamp: Machines
var set_def: Dictionary
var from := Vector3(0, 3.0, 9.0)
var look := Vector3(0, 1.0, 0)
var fov := 44.0
var _now_look := Vector3(0, 1, 0)
var _trauma := 0.0
var _t := 0.0
var drift := 1.0
var spot_target := Vector3.ZERO
var _tween: Tween


func _init(id: String) -> void:
	set_def = SETS[id]
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(set_def.sky)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(set_def.ambient)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(set_def.fog)
	env.fog_density = set_def.density
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.022
		env.volumetric_fog_albedo = Color(set_def.fog).lightened(0.3)
		env.volumetric_fog_length = 40
		env.ssao_enabled = true
		env.ssr_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	key.rotation_degrees = Vector3(-48, 28, 0)
	key.light_color = Color(set_def.key)
	key.light_energy = set_def.key_e
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30
	add_child(key)
	for i in 2:
		var o := OmniLight3D.new()
		o.light_color = Color(set_def.rims[i])
		o.light_energy = 4.0
		o.omni_range = 11
		o.position = Vector3(-7 + i * 14, 3.2, -4)
		add_child(o)
	spot.position = Vector3(0, 7.5, 3.5)
	spot.spot_range = 16
	spot.spot_angle = 14
	spot.spot_attenuation = 0.4
	spot.light_color = Color("fff0c8")
	spot.light_energy = 5.0
	spot.light_volumetric_fog_energy = 3.0
	spot.shadow_enabled = true
	add_child(spot)
	lamp = Machines.new("ottoline")
	lamp.position = Vector3(0, 3.6, -3.4)
	lamp.scale = Vector3.ONE * 1.1
	add_child(lamp)
	_floor()
	call("_set_" + id)
	add_child(cam)
	cam.current = true
	cam.position = from


func _floor() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(set_def.floor)
	m.roughness = 0.75
	var n := FastNoiseLite.new()
	n.frequency = 0.012
	n.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.seamless = true
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.45, 0.45, 0.5), Color(1.25, 1.25, 1.2)])
	tex.color_ramp = ramp
	m.albedo_texture = tex
	var rough := NoiseTexture2D.new()
	rough.noise = n
	rough.seamless = true
	var rr := Gradient.new()
	rr.offsets = PackedFloat32Array([0.0, 0.42, 0.55, 1.0])
	rr.colors = PackedColorArray([Color(set_def.wet, 0, 0), Color(set_def.wet, 0, 0), Color(0.8, 0, 0), Color(1, 0, 0)])
	rough.color_ramp = rr
	m.roughness_texture = rough
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.13
	Kit.add(self, Kit.loft([[-0.4, 15, 11], [0, 15, 11]], 36), m)


func put(id: String, x: float, z: float, s := 1.0, r := 0.0) -> Node3D:
	var n := Props.build(id)
	n.position = Vector3(x, 0, z)
	n.scale = Vector3.ONE * s
	n.rotation_degrees.y = r
	add_child(n)
	return n


func _set_moor() -> void:
	for i in 17:
		var a := lerpf(-0.15, PI + 0.15, i / 16.0)
		put(["stalk", "stalk2", "stalk", "rock"][i % 4], cos(a) * randf_range(8.5, 11), -sin(a) * randf_range(5, 8.5), randf_range(1.1, 2.1), randf() * 360)
	for i in 30:
		put("fern", randf_range(-9, 9), [randf_range(-6, -2.8), randf_range(2.8, 4.5)][i % 2], randf_range(0.6, 1.1), randf() * 360)
	put("stone", -1.5, -5.5, 1.7, 10)
	_air(Color("a8ffd8"), 60)


func _set_vault() -> void:
	for i in 9:
		put("pillar", -8 + i * 2.0, -5.2 - 1.2 * sin(i * PI / 8), 1.9, 0)
	put("tide", 0, -7.5, 2.2)
	for x in [-9.0, 9.0]:
		put("pillar", x, -1.5, 2.0)
		put("pillar", x, 2.0, 2.0)
	for i in 6: put("rubble", randf_range(-7, 7), randf_range(-4, -2.8), 1.2, randf() * 360)
	Kit.add(self, Kit.box(26, 12, 0.5), Kit.mat(Color("2c2848"), {"outline": false, "grime": 0.3}), Vector3(0, 5, -9.5))
	_air(Color("c8a0ff"), 50)


func _set_hold() -> void:
	var wall := Kit.mat(Color("4a566c"), {"outline": false, "grime": 0.25})
	Kit.add(self, Kit.box(30, 9, 0.5), wall, Vector3(0, 4.4, -7.5))
	for i in 9:
		Kit.add(self, Kit.box(0.35, 9, 0.5), Kit.mat(Color("333d50")), Vector3(-12 + i * 3, 4.4, -7.1))
		if i % 2: Kit.add(self, Kit.box(1.6, 0.12, 0.1), Kit.glow(Color("ffd9a0"), 1.6), Vector3(-10.5 + i * 3, 5.2, -7.1))
	for x in [-12.5, 12.5]:
		Kit.add(self, Kit.box(0.5, 9, 24), wall, Vector3(x, 4.4, 1))
		for i in 6: Kit.add(self, Kit.box(0.4, 9, 0.35), Kit.mat(Color("333d50")), Vector3(x * 0.97, 4.4, -5.5 + i * 3))
		for i in 3: put("crate", x * 0.86, -1.5 + i * 2.6, 1.5, i * 17.0)
	for y in [2.6, 3.0]:
		Kit.add(self, Kit.tube(0.12, 0.12, 28), Kit.mat(Color("a85a3a") if y < 2.8 else Color("4a7a8a")), Vector3(0, y, -6.8), Vector3(0, 0, 90))
	for p in [[-8, -4.5], [-7, -5.2], [-7.4, -4.3], [8, -4.6], [7.1, -5.3], [9, -3], [-9.4, -2.5]]:
		var c := put("crate", p[0], p[1], 1.5, randf_range(-20, 20))
		if randf() < 0.5:
			put("crate", p[0] + 0.1, p[1], 1.2, 30).position.y = 1.2
	for x in [-5.2, 5.6, 4.7]: put("barrel", x, -5.4, 1.4)
	_air(Color("ffd8a8"), 30)


func _air(c: Color, n: int) -> void:
	var p := CPUParticles3D.new()
	p.mesh = Kit.ball(0.018)
	p.material_override = Kit.glow(c, 2.0)
	p.amount = n
	p.lifetime = 9
	p.preprocess = 9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 2.5, 5)
	p.position.y = 2.2
	p.gravity = Vector3.ZERO
	p.direction = Vector3(1, 0.3, 0)
	p.spread = 60
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	add_child(p)


func shot(pos: Vector3, at: Vector3, time := 0.6, f := 44.0) -> void:
	if _tween: _tween.kill()
	if time <= 0:
		from = pos
		look = at
		fov = f
		_now_look = at
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "from", pos, time)
	_tween.tween_property(self, "look", at, time)
	_tween.tween_property(self, "fov", f, time)


func home(time := 0.7) -> void:
	shot(Vector3(0.0, 3.0, 9.0), Vector3(0, 1.0, 0), time)


func shake(a: float) -> void:
	_trauma = minf(1.0, _trauma + a)


func blackout(on: bool) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(key, "light_energy", 0.08 if on else float(set_def.key_e), 0.3)
	t.tween_property(env, "ambient_light_energy", 0.16 if on else 0.55, 0.3)
	t.tween_property(spot, "light_energy", 14.0 if on else 5.0, 0.3)


func _process(delta: float) -> void:
	_t += delta
	_trauma = maxf(0, _trauma - delta * 1.6)
	var s := _trauma * _trauma
	cam.position = from + Vector3(sin(_t * 0.31) * 0.5, sin(_t * 0.23) * 0.16, 0) * drift + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * s * 0.6
	cam.fov = fov
	cam.look_at(look + Vector3(sin(_t * 0.27) * 0.12, 0, 0) * drift)
	cam.rotate_object_local(Vector3.BACK, randf_range(-1, 1) * s * 0.05)
	var aim := spot_target + Vector3(0, 0.6, 0)
	spot.position = spot.position.lerp(Vector3(spot_target.x * 0.6, 7.5, 3.0), 1.0 - exp(-4 * delta))
	var to := spot.global_transform.looking_at(aim, Vector3.UP)
	spot.global_transform.basis = Basis(spot.global_basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), 1.0 - exp(-7 * delta)))
	lamp.position = Vector3(sin(_t * 0.4) * 1.6 + spot_target.x * 0.3, 3.7 + sin(_t * 0.9) * 0.15, -3.4)
	var flat := (spot_target + Vector3(0, 1, 0)) - lamp.position
	lamp.rotation.y = lerp_angle(lamp.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-3 * delta))
