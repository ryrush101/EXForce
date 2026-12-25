class_name DieView
extends SubViewportContainer
## A 20-sided die in its own little 3D world. roll(n) tumbles it and lands with n facing you.

var view := SubViewport.new()
var die := Node3D.new()
var faces := []       # [normal, up] for each number, 1 to 20
var _body: ShaderMaterial
var _spin := Vector3.ZERO
var _labels := []


func _init(size_px := 150) -> void:
	custom_minimum_size = Vector2(size_px, size_px)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("7a86c0")
	e.environment.ambient_light_energy = 0.6
	view.add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, -30, 0)
	l.light_energy = 1.4
	view.add_child(l)
	var c := Camera3D.new()
	c.position = Vector3(0, 0, 4.0)
	c.fov = 36
	view.add_child(c)
	view.add_child(die)
	_build()


func _build() -> void:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var v := []
	for p in [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]]:
		v.append(Vector3(p[0], p[1], p[2]).normalized() * 1.05)
	var tris := []
	for a in 12:
		for b in range(a + 1, 12):
			for c in range(b + 1, 12):
				if v[a].distance_to(v[b]) < 1.2 and v[b].distance_to(v[c]) < 1.2 and v[a].distance_to(v[c]) < 1.2:
					tris.append([a, b, c])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals := []
	for t in tris:
		var n: Vector3 = (v[t[0]] + v[t[1]] + v[t[2]]).normalized()
		normals.append(n)
		var order: Array = t if (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]]).dot(n) < 0 else [t[0], t[2], t[1]]
		st.set_normal(n)
		for i in order:
			st.add_vertex(v[i])
	_body = Kit.mat(Color("7a1f35"), {"gloss": 1.0, "rim": 0.6, "grime": 0.18, "outline": false})
	Kit.add(die, st.commit(), _body)
	# Opposite faces add up to 21, as on a real die.
	var number := {}
	var next := 1
	for i in 20:
		if number.has(i):
			continue
		var value := next if next % 2 else 21 - next
		number[i] = value
		for j in 20:
			if normals[i].dot(normals[j]) < -0.99:
				number[j] = 21 - value
		next += 1
	faces.resize(21)
	for i in 20:
		var n: Vector3 = normals[i]
		var up: Vector3 = (v[tris[i][0]] - n * v[tris[i][0]].dot(n)).normalized()
		faces[number[i]] = [n, up]
		var l := Label3D.new()
		l.text = str(number[i]) + ("." if number[i] in [6, 9] else "")
		l.font = UI.BOLD
		l.font_size = 92
		l.pixel_size = 0.0042
		l.outline_size = 0
		l.modulate = Color("ffe2a8")
		l.shaded = false
		l.double_sided = false
		die.add_child(l)
		l.basis = Basis(up.cross(n), up, n)
		l.position = n * 0.85
		_labels.append(l)


func tint(c: Color) -> void:
	_body.set_shader_parameter("albedo", c)


func _process(delta: float) -> void:
	if _spin != Vector3.ZERO:
		die.rotate(_spin.normalized(), _spin.length() * delta)


func roll(n: int, seconds := 0.75) -> void:
	tint(Color("7a1f35"))
	var f: Array = faces[n]
	var target := Basis((f[1] as Vector3).cross(f[0]), f[1], f[0]).inverse().get_rotation_quaternion()
	if seconds <= 0.0:
		die.quaternion = target
		return
	Sfx.play("dice", randf_range(0.92, 1.1))
	_spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * 17.0
	var t := create_tween().set_parallel()
	die.position = Vector3(-2.2, 0.9, -0.5)
	t.tween_property(die, "position:x", 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(die, "position:y", 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	t.tween_property(die, "position:z", 0.0, seconds)
	await get_tree().create_timer(seconds * 0.72).timeout
	_spin = Vector3.ZERO
	var t2 := create_tween()
	t2.tween_property(die, "quaternion", target, seconds * 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await t2.finished
	Sfx.play("dice_land")
	tint(Color("c8922a") if n == 20 else (Color("3a3a48") if n == 1 else Color("7a1f35")))
