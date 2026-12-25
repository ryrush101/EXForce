class_name Tender
extends SubViewport
## The Understudy herself: a small 3D model filmed at pixel-art size.

var ship := Node3D.new()
var flames := []
var thrust := 0.0
var _t := 0.0


func _init(px := 96, zoom := 5.6, tilt := -48.0) -> void:
	size = Vector2i(px, px)
	own_world_3d = true
	transparent_bg = true
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("6a78b0")
	e.environment.ambient_light_energy = 0.6
	add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, -40, 0)
	l.light_color = Color("ffe6c0")
	l.light_energy = 1.4
	add_child(l)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = zoom
	c.rotation_degrees.x = tilt
	c.position = c.basis.z * 12
	add_child(c)
	add_child(ship)
	_build()


func _build() -> void:
	var o := {"outline": false, "gloss": 0.5, "grime": 0.25}
	var hull := Kit.mat(Color("7f8fa6"), o)
	var dark := Kit.mat(Color("3f4a60"), o)
	var patch := Kit.mat(Color("b0683c"), o)
	var cream := Kit.mat(Color("e4dcc6"), o)
	# A fat, honest hull with the nose toward +Z.
	Kit.add(ship, Kit.loft([[-1.6, 0.42, 0.36, 0, 0], [-1.3, 0.62, 0.48], [0.4, 0.66, 0.5], [1.1, 0.5, 0.4], [1.6, 0.26, 0.22]], 14, 3.0), hull, Vector3.ZERO, Vector3(90, 0, 0))
	Kit.add(ship, Kit.box(0.9, 0.16, 1.7), cream, Vector3(0, 0.46, -0.3))
	Kit.add(ship, Kit.box(0.62, 0.34, 0.6), hull, Vector3(0, 0.62, 0.62))
	Kit.add(ship, Kit.box(0.54, 0.14, 0.08), Kit.glow(Color("7fe0ff"), 2.0), Vector3(0, 0.68, 0.92))
	Kit.add(ship, Kit.box(0.5, 0.12, 0.7), patch, Vector3(0.36, 0.5, -0.7), Vector3(0, 9, 0))
	Kit.add(ship, Kit.box(0.16, 0.5, 0.9), dark, Vector3(-0.66, 0.06, 0.1))
	# Two engines that came from two different ships.
	for s in [[1.0, 0.34, hull, 1.5], [-1.0, 0.27, patch, 1.9]]:
		Kit.add(ship, Kit.box(0.6, 0.12, 0.5), dark, Vector3(s[0] * 0.75, 0, -0.8))
		Kit.add(ship, Kit.tube(s[1], s[1] * 0.86, s[3]), s[2], Vector3(s[0] * 1.12, 0, -1.7), Vector3(90, 0, 0))
		Kit.add(ship, Kit.ring(s[1] * 0.85, 0.05), dark, Vector3(s[0] * 1.12, 0, -1.72), Vector3(90, 0, 0))
		var f := Kit.add(ship, Kit.loft([[0, s[1] * 0.75, s[1] * 0.75], [0.6, s[1] * 0.4, s[1] * 0.4], [1.2, 0.02, 0.02]], 10), Kit.glow(Color("8fd8ff") if s[0] > 0 else Color("ffb060"), 2.6), Vector3(s[0] * 1.12, 0, -1.75), Vector3(-90, 0, 0))
		flames.append(f)
	# Crane arm, dish, and Ottoline's lamp on the prow.
	Kit.add(ship, Kit.tube(0.05, 0.04, 1.3), dark, Vector3(-0.3, 0.6, -0.9), Vector3(62, 24, 0))
	Kit.add(ship, Kit.loft([[0, 0.04, 0.04], [0.1, 0.24, 0.24], [0.14, 0.26, 0.26]], 12), cream, Vector3(0.2, 0.62, -0.2), Vector3(-30, 0, -20))
	Kit.add(ship, Kit.ball(0.12), Kit.glow(Color("ffe2a8"), 3.0), Vector3(0, 0.1, 1.62))


func _process(delta: float) -> void:
	_t += delta
	for i in 2:
		flames[i].scale = Vector3(1, maxf(0.05, thrust * (0.85 + 0.25 * sin(_t * 31 + i * 2))), 1)
	ship.position.y = sin(_t * 1.3) * 0.05


func heading(dir: Vector2, bank := 0.0) -> void:
	ship.rotation = Vector3(0, atan2(dir.x, dir.y), bank)
