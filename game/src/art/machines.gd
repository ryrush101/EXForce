class_name Machines
extends Node3D
## Everyone who isn't human: the Hask in their ceramic bells, their paperwork drones, and Ottoline.
## Shares the Rig interface: play(), flash(), muzzle_position(), center().

const GLAZE := {"bailiff": ["d8cfc0", "a8402f", "ff9a4a"], "squall": ["3d5f73", "d8cfc0", "8fe8ff"], "adjudicator": ["2f2b3d", "d9a441", "d08bff"], "bell": ["b8c4b0", "5a7a5a", "ffe08a"]}
signal event(name: String)
var kind := ""
var look := {}
var talking := false
var breathing := true
var stance := {}
var mats: Array[ShaderMaterial] = []
var body: Node3D
var hands: Array[Node3D] = []
var spin: Array[Node3D] = []
var cloud: Array[MeshInstance3D] = []
var core: OmniLight3D
var muzzle: Node3D
var height := 1.0
var _home := []
var _t := randf() * 10.0
var _off := Vector3.ZERO
var _rot := Vector3.ZERO
var _reach := [Vector3.ZERO, Vector3.ZERO]
var _tween: Tween
var _drop := 0.0


func _init(k := "bailiff") -> void:
	kind = k
	look = {"kind": k}
	body = Kit.node(self)
	match k:
		"drone": _drone()
		"ottoline": _ottoline()
		_: _hask()
	for h in hands:
		_home.append(h.position)


func m(c: Color, o := {}) -> ShaderMaterial:
	var x := Kit.mat(c, o)
	mats.append(x)
	return x


func _hask() -> void:
	var g: Array = GLAZE[kind]
	var glaze := m(Color(g[0]), {"gloss": 1.0, "grime": 0.1})
	var band := m(Color(g[1]), {"gloss": 0.8})
	var iron := m(Color("2b2a33"), {"gloss": 0.7})
	var storm := Color(g[2])
	var big := kind == "adjudicator"
	var tall := kind == "squall"
	var s := 1.45 if big else 1.0
	height = s
	body.scale = Vector3.ONE * s
	var y := 0.72
	var r := 0.4 if tall else 0.5
	var h := 1.25 if tall else 1.0
	# The bell itself, open at the bottom.
	Kit.add(body, Kit.loft([[0.0, r * 1.08, r * 1.08], [0.04, r * 1.12, r * 1.12], [0.1, r * 1.03, r * 1.03], [h * 0.35, r * 0.86, r * 0.86], [h * 0.65, r * 0.74, r * 0.74], [h * 0.86, r * 0.52, r * 0.52], [h * 0.96, r * 0.22, r * 0.22], [h * 1.0, 0.03, 0.03]], 24), glaze, Vector3(0, y, 0))
	for b in [[0.13, 1.03], [0.6, 0.79]]:
		Kit.add(body, Kit.loft([[-0.03, r * b[1] * 0.99, r * b[1] * 0.99], [-0.02, r * b[1] * 1.03, r * b[1] * 1.03], [0.02, r * b[1] * 1.02, r * b[1] * 1.02], [0.03, r * b[1] * 0.96, r * b[1] * 0.96]], 24), band, Vector3(0, y + h * b[0], 0))
	Kit.add(body, Kit.ring(0.09, 0.022), iron, Vector3(0, y + h * 1.06, 0), Vector3(90, 0, 0))
	# Two sight slots and hairline cracks where the storm shows through.
	for x in [-1.0, 1.0]:
		Kit.add(body, Kit.box(0.13, 0.035, 0.03), Kit.glow(storm, 3.5), Vector3(0.1 * x, y + h * 0.47, r * 0.81), Vector3(-9, 7 * x, -14 * x))
	for i in 6:
		var a := i * 1.9 + 0.8
		var yy := 0.2 + 0.09 * (i % 5)
		Kit.add(body, Kit.box(0.012, 0.13, 0.012), Kit.glow(storm, 2.0), Vector3(sin(a) * r * 0.93, y + yy, cos(a) * r * 0.93), Vector3(0, rad_to_deg(a), 28 * (1 if i % 2 else -1)))
	# Weather below the rim.
	for i in 5:
		var c := Kit.add(body, Kit.ball(0.26 - i * 0.035, 0.12, 0.26 - i * 0.035), _vapor(storm, 0.75 - i * 0.11), Vector3(0, y - 0.05 - i * 0.13, 0))
		cloud.append(c)
	core = OmniLight3D.new()
	core.light_color = storm
	core.light_energy = 1.6
	core.omni_range = 2.6
	core.position = Vector3(0, 0.45, 0)
	body.add_child(core)
	# Unpaid notices, hung on wires.
	for i in 3:
		Kit.add(body, Kit.box(0.09, 0.15, 0.008), m(Color("efe6cc")), Vector3(-0.2 + i * 0.2, y + h * 0.2, r * 1.0), Vector3(-8, 0, 6 - i * 7))
		Kit.add(body, Kit.tube(0.018, 0.018, 0.012), band, Vector3(-0.2 + i * 0.2, y + h * 0.17, r * 1.02), Vector3(80, 0, 0))
	for x in [1.0, -1.0]:
		var hnd := Kit.node(body, Vector3(0.72 * x, y + 0.32, 0.22))
		hands.append(hnd)
		if tall:
			Kit.add(hnd, Kit.loft([[-0.16, 0.02, 0.02], [-0.05, 0.07, 0.07], [0.06, 0.05, 0.05], [0.2, 0.012, 0.012]], 10), glaze)
			Kit.add(hnd, Kit.ring(0.1, 0.012), Kit.glow(storm, 2.4))
		else:
			Kit.add(hnd, Kit.loft([[-0.14, 0.09, 0.08], [-0.1, 0.12, 0.1], [0.06, 0.11, 0.095], [0.12, 0.08, 0.07]], 14, 3.0), glaze)
			Kit.add(hnd, Kit.tube(0.1, 0.1, 0.05), band, Vector3(0, 0.12, 0))
			for f in 3:
				Kit.add(hnd, Kit.limb(0.034, 0.024, 0.1), iron, Vector3(-0.06 + f * 0.06, -0.12, 0.02), Vector3(-24, 0, 0))
	if tall:
		for i in 2:
			var sp := Kit.node(body, Vector3(0, y + h * (0.35 + i * 0.4), 0), Vector3(12 - i * 24, 0, 6))
			Kit.add(sp, Kit.ring(r * 1.55 - i * 0.12, 0.014), band)
			for k in 4:
				Kit.add(sp, Kit.ball(0.04), Kit.glow(storm, 3.0), Vector3(cos(k * PI / 2) * (r * 1.55 - i * 0.12), 0, sin(k * PI / 2) * (r * 1.55 - i * 0.12)))
			spin.append(sp)
	else:
		# The stamp of office: a hammer that is also a rubber stamp.
		var g2 := Kit.node(hands[1], Vector3(0, -0.12, 0.05), Vector3(70, 0, 0))
		Kit.add(g2, Kit.tube(0.028, 0.028, 0.7), iron, Vector3(0, 0.22, 0))
		Kit.add(g2, Kit.box(0.3, 0.12, 0.3), band, Vector3(0, 0.62, 0))
		Kit.add(g2, Kit.box(0.26, 0.05, 0.26), Kit.glow(Color("ff5a4a"), 1.5), Vector3(0, 0.7, 0))
	if big:
		for x in [1.0, -1.0]:
			var side := Kit.node(body, Vector3(0.62 * x, y + 0.95, -0.12), Vector3(0, 0, -16 * x))
			Kit.add(side, Kit.loft([[0, 0.2, 0.2], [0.03, 0.21, 0.21], [0.18, 0.15, 0.15], [0.3, 0.05, 0.05]], 16), glaze)
			Kit.add(side, Kit.ball(0.09), Kit.glow(storm, 3.0), Vector3(0, -0.04, 0))
		var halo := Kit.node(body, Vector3(0, y + 1.0, -0.35), Vector3(90, 0, 0))
		Kit.add(halo, Kit.ring(0.72, 0.025), band)
		for k in 12:
			Kit.add(halo, Kit.box(0.05, 0.03, 0.13), band, Vector3(cos(k * TAU / 12) * 0.8, 0, sin(k * TAU / 12) * 0.8), Vector3(0, -k * 30 + 90, 0))
		spin.append(halo)
	muzzle = Kit.node(body, Vector3(0, y + 0.3, 0.75))


func _vapor(c: Color, a: float) -> StandardMaterial3D:
	var v := StandardMaterial3D.new()
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v.albedo_color = Color(c, a * 0.55)
	v.emission_enabled = true
	v.emission = c
	v.emission_energy_multiplier = 0.9
	v.rim_enabled = true
	return v


func _drone() -> void:
	var case := m(Color("5d6b58"), {"gloss": 0.6})
	var cream := m(Color("efe6cc"))
	var iron := m(Color("2b2a33"), {"gloss": 0.7})
	var red := Color("ff5a4a")
	Kit.add(body, Kit.box(0.62, 0.3, 0.46), case, Vector3(0, 1.1, 0))
	Kit.add(body, Kit.loft([[0, 0.24, 0.16], [0.02, 0.26, 0.18], [0.13, 0.2, 0.12], [0.16, 0.16, 0.08]], 14, 4.0), iron, Vector3(0, 1.25, -0.02))
	Kit.add(body, Kit.tube(0.055, 0.055, 0.68), iron, Vector3(0, 1.36, -0.1), Vector3(0, 0, 90))
	Kit.add(body, Kit.box(0.4, 0.34, 0.012), cream, Vector3(0, 1.52, -0.12), Vector3(-14, 0, 0))
	for i in 4:
		Kit.add(body, Kit.box(0.28, 0.012, 0.014), iron, Vector3(0, 1.43 + i * 0.055, -0.095 - i * 0.013), Vector3(-14, 0, 0))
	for row in 3:
		for k in 6:
			Kit.add(body, Kit.tube(0.026, 0.026, 0.03, 8), cream, Vector3(-0.2 + k * 0.08, 1.06 + row * 0.055, 0.25 - row * 0.02), Vector3(70, 0, 0))
	Kit.add(body, Kit.ball(0.07), iron, Vector3(0, 1.0, 0.26))
	Kit.add(body, Kit.ball(0.045), Kit.glow(red, 4.0), Vector3(0, 1.0, 0.3))
	for x in [1.0, -1.0]:
		var w := Kit.node(body, Vector3(0.42 * x, 1.2, 0))
		spin.append(w)
		Kit.add(w, Kit.tube(0.03, 0.03, 0.16), iron)
		for b in 4:
			Kit.add(w, Kit.box(0.3, 0.01, 0.1), cream, Vector3(cos(b * PI / 2) * 0.2, 0.1, sin(b * PI / 2) * 0.2), Vector3(10, -b * 90, 0))
		var claw := Kit.node(body, Vector3(0.2 * x, 0.9, 0.12))
		hands.append(claw)
		Kit.add(claw, Kit.limb(0.03, 0.02, 0.22), iron)
		Kit.add(claw, Kit.box(0.1, 0.05, 0.1), m(Color("a8402f")), Vector3(0, -0.26, 0))
	core = OmniLight3D.new()
	core.light_color = red
	core.light_energy = 0.8
	core.omni_range = 1.8
	core.position = Vector3(0, 0.9, 0.4)
	body.add_child(core)
	muzzle = Kit.node(body, Vector3(0, 1.0, 0.4))


func _ottoline() -> void:
	var brass := m(Color("c98a35"), {"gloss": 1.0, "grime": 0.25})
	var old := m(Color("7a5226"), {"gloss": 0.7, "grime": 0.3})
	var iron := m(Color("2a2630"), {"gloss": 0.7})
	var velvet := m(Color("7a1f35"), {"gloss": 0.1})
	var light := Color("ffe2a8")
	var g := Kit.node(body, Vector3(0, 1.35, 0))
	# Lamp barrel pointing forward, with a lens, barn doors and a dented hood.
	Kit.add(g, Kit.loft([[-0.24, 0.1, 0.1], [-0.2, 0.16, 0.16], [-0.05, 0.19, 0.19], [0.12, 0.2, 0.2], [0.2, 0.225, 0.225], [0.24, 0.215, 0.215]], 20), brass, Vector3.ZERO, Vector3(90, 0, 0))
	for z in [-0.12, -0.05, 0.02]:
		Kit.add(g, Kit.ring(0.195, 0.012), old, Vector3(0, 0, z), Vector3(90, 0, 0))
	var lens := Kit.add(g, Kit.loft([[0, 0.185, 0.185], [0.03, 0.17, 0.17], [0.055, 0.1, 0.1], [0.065, 0.03, 0.03]], 20), Kit.glow(light, 2.2), Vector3(0, 0, 0.225), Vector3(90, 0, 0))
	lens.name = "Lens"
	Kit.add(g, Kit.ring(0.12, 0.006), old, Vector3(0, 0, 0.268), Vector3(90, 0, 0))
	for d in [[Vector3(0, 0.24, 0.31), Vector3(-38, 0, 0), Vector2(0.34, 0.16)], [Vector3(0, -0.24, 0.31), Vector3(38, 0, 0), Vector2(0.34, 0.16)], [Vector3(0.25, 0, 0.3), Vector3(0, 0, 90), Vector2(0.3, 0.13)], [Vector3(-0.25, 0, 0.3), Vector3(0, 0, 90), Vector2(0.3, 0.13)]]:
		var hinge := Kit.node(g, d[0], d[1])
		hands.append(hinge)
		Kit.add(hinge, Kit.box(d[2].x, 0.012, d[2].y), iron)
	Kit.add(g, Kit.loft([[0, 0.11, 0.11], [0.05, 0.1, 0.1], [0.07, 0.13, 0.13], [0.1, 0.12, 0.12], [0.13, 0.03, 0.03]], 16), old, Vector3(0, 0.18, -0.06))
	for x in [1.0, -1.0]:
		Kit.add(g, Kit.box(0.025, 0.3, 0.05), iron, Vector3(0.235 * x, 0.1, 0))
		Kit.add(g, Kit.tube(0.035, 0.035, 0.05), brass, Vector3(0.25 * x, 0, 0), Vector3(0, 0, 90))
	Kit.add(g, Kit.box(0.5, 0.03, 0.05), iron, Vector3(0, 0.26, 0))
	Kit.add(g, Kit.tube(0.02, 0.02, 0.12), iron, Vector3(0, 0.33, 0))
	var r := Kit.node(g, Vector3(0, 0.4, 0))
	spin.append(r)
	for b in 3:
		Kit.add(r, Kit.box(0.42, 0.01, 0.07), brass, Vector3(cos(b * TAU / 3) * 0.24, 0, sin(b * TAU / 3) * 0.24), Vector3(12, -b * 120, 0))
	# A scrap of the old house curtain, worn as a scarf.
	Kit.add(g, Kit.loft([[-0.03, 0.2, 0.2], [0, 0.225, 0.225], [0.03, 0.2, 0.2]], 18), velvet, Vector3(0, 0, -0.16), Vector3(90, 0, 0))
	Kit.add(g, Kit.box(0.09, 0.34, 0.02), velvet, Vector3(0.12, -0.3, -0.17), Vector3(8, 0, 8))
	Kit.add(g, Kit.box(0.07, 0.26, 0.02), velvet, Vector3(0.03, -0.27, -0.18), Vector3(4, 0, -6))
	core = OmniLight3D.new()
	core.light_color = light
	core.light_energy = 1.0
	core.omni_range = 2.5
	core.position = Vector3(0, 1.35, 0.6)
	body.add_child(core)
	muzzle = Kit.node(body, Vector3(0, 1.35, 0.4))


func _process(delta: float) -> void:
	if breathing:
		_t += delta
		update_pose(_t, delta)


func update_pose(t: float, delta := 0.016) -> void:
	var bob := sin(t * 2.1) * 0.05
	body.position = _off + Vector3(0, bob - _drop, 0)
	body.rotation_degrees = _rot + Vector3(sin(t * 1.3) * 2.0, sin(t * 0.8) * 3.0, sin(t * 1.7) * 2.5)
	if talking and kind == "ottoline":
		body.rotation_degrees += Vector3(sin(t * 7.0) * 5.0, sin(t * 3.1) * 9.0, 0)
	for i in hands.size():
		if kind == "ottoline":
			hands[i].rotation_degrees.x += sin(t * (9.0 if talking else 1.5) + i) * (1.4 if talking else 0.12)
			continue
		hands[i].position = _home[i] + Vector3(0, sin(t * 2.6 + i * 2.0) * 0.04, 0) + _reach[i % 2]
	for i in spin.size():
		var sp := 26.0 if kind in ["drone", "ottoline"] else 1.4
		if kind == "adjudicator": sp = 0.5
		spin[i].rotate_object_local(Vector3.UP, delta * sp * (1 if i % 2 else -1))
	for i in cloud.size():
		cloud[i].position.x = sin(t * 2.4 + i * 1.1) * 0.05 * (i + 1) * 0.6
		cloud[i].position.z = cos(t * 1.9 + i * 1.3) * 0.05 * (i + 1) * 0.6
		cloud[i].scale = Vector3.ONE * (1.0 + sin(t * 5.0 + i * 1.7) * 0.08)
	if core:
		core.light_energy = (1.6 if kind != "ottoline" else 1.0) * (0.85 + 0.15 * sin(t * 13.0) * sin(t * 5.0))


func walk_pose(phase: float, _run := 1.0) -> void:
	_rot = Vector3(9, 0, 0)
	update_pose(phase * TAU / 2.1, 0.05)


func set_stance(s: Dictionary) -> void:
	stance = s


func _set_rot(v: Vector3) -> void: _rot = v
func _set_off(v: Vector3) -> void: _off = v
func _set_reach(v: Vector3, i: int) -> void: _reach[i] = v


func play(anim: String, hold := false) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var t := _tween
	match anim:
		"swing":
			t.tween_method(_set_reach.bind(1), _reach[1], Vector3(0.25, 0.75, -0.35), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_method(_set_rot, _rot, Vector3(-16, 18, 0), 0.32)
			t.tween_method(_set_reach.bind(1), Vector3(0.25, 0.75, -0.35), Vector3(0.4, -0.5, 0.65), 0.1)
			t.parallel().tween_method(_set_rot, Vector3(-16, 18, 0), Vector3(26, -14, 0), 0.1)
			t.tween_callback(event.emit.bind("impact"))
			t.tween_interval(0.3)
		"shoot", "cast", "throw", "raise":
			t.tween_method(_set_rot, _rot, Vector3(-18, 0, 0), 0.3)
			t.parallel().tween_method(_set_reach.bind(0), _reach[0], Vector3(-0.1, 0.45, 0.1), 0.3)
			t.parallel().tween_method(_set_reach.bind(1), _reach[1], Vector3(0.1, 0.45, 0.1), 0.3)
			t.tween_method(_set_rot, Vector3(-18, 0, 0), Vector3(16, 0, 0), 0.1)
			t.parallel().tween_method(_set_reach.bind(0), Vector3(-0.1, 0.45, 0.1), Vector3(-0.35, 0.05, 0.55), 0.1)
			t.parallel().tween_method(_set_reach.bind(1), Vector3(0.1, 0.45, 0.1), Vector3(0.35, 0.05, 0.55), 0.1)
			t.tween_callback(event.emit.bind("impact"))
			t.tween_interval(0.3)
		"hit":
			t.tween_method(_set_off, _off, Vector3(0, 0.05, -0.3), 0.06)
			t.parallel().tween_method(_set_rot, _rot, Vector3(-24, 10, 8), 0.06)
			t.tween_interval(0.06)
		"dodge":
			t.tween_method(_set_off, _off, Vector3(0.6, 0.1, -0.1), 0.12)
			t.parallel().tween_method(_set_rot, _rot, Vector3(0, 0, -20), 0.12)
			t.tween_interval(0.12)
		"guard":
			t.tween_method(_set_reach.bind(0), _reach[0], Vector3(-0.42, 0.05, 0.42), 0.18)
			t.parallel().tween_method(_set_reach.bind(1), _reach[1], Vector3(0.42, 0.05, 0.42), 0.18)
			t.tween_callback(event.emit.bind("impact"))
			t.tween_interval(0.4)
		"fall":
			t.tween_method(_set_rot, _rot, Vector3(24, 30, 62), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(self, "_drop", 0.62 * height, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(core, "light_energy", 0.0, 0.4)
			hold = true
		_:
			t.tween_method(_set_rot, _rot, Vector3(0, 360, 0), 0.6)
			t.tween_callback(func(): _rot = Vector3.ZERO)
	if not hold:
		t.tween_method(_set_rot, Vector3(6, 0, 0), Vector3.ZERO, 0.25)
		t.parallel().tween_method(_set_off, Vector3.ZERO, Vector3.ZERO, 0.25)
		t.parallel().tween_method(func(k: float): _reach = [_reach[0].lerp(Vector3.ZERO, k), _reach[1].lerp(Vector3.ZERO, k)], 0.0, 1.0, 0.25)
	await t.finished


func flash(amount := 1.0) -> void:
	var t := create_tween()
	t.tween_method(func(v): for x in mats: x.set_shader_parameter("flash", v), amount, 0.0, 0.22)


func muzzle_position() -> Vector3:
	return muzzle.global_position


func center() -> Vector3:
	return global_position + Vector3(0, 1.15 * height, 0)
