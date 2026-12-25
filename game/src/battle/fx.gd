class_name Fx
extends Node3D
## Every flash, bolt and shockwave on the fight stage. Each effect cleans up after itself.

signal shake(amount: float)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _gone(n: Node, after: float) -> void:
	get_tree().create_timer(after).timeout.connect(n.queue_free)


func flash(at: Vector3, color: Color, energy := 6.0, time := 0.3, size := 7.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = size
	add_child(l)
	l.global_position = at
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, time).from(energy)
	t.tween_callback(l.queue_free)


func burst(at: Vector3, color: Color, n := 24, speed := 5.0, size := 0.06, life := 0.6, gravity := -9.0, dir := Vector3.UP, spread := 180.0, mesh: Mesh = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh if mesh else Kit.box(size, size, size)
	p.material_override = Kit.glow(color, 2.2)
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	add_child(p)
	p.global_position = at
	p.emitting = true
	_gone(p, life + 0.4)
	return p


func ring(at: Vector3, color: Color, radius := 2.5, time := 0.45, rot := Vector3.ZERO, thick := 0.05) -> void:
	var m := Kit.add(self, Kit.ring(1.0, thick), _fade_mat(color), Vector3.ZERO, rot)
	m.global_position = at
	m.scale = Vector3.ONE * 0.1
	var t := create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * radius, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	t.tween_property(m.material_override, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(m.queue_free)


func _fade_mat(color: Color, a := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6, a)
	return m


func line(a: Vector3, b: Vector3, color: Color, width := 0.04, time := 0.18) -> void:
	var m := Kit.add(self, Kit.tube(1.0, 1.0, 1.0, 8), _fade_mat(color))
	m.global_position = (a + b) / 2.0
	var d := b - a
	m.global_basis = _along(d) * Basis.from_scale(Vector3(width, d.length(), width))
	var t := create_tween().set_parallel()
	t.tween_property(m.material_override, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(m.queue_free)


func _along(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


func lightning(a: Vector3, b: Vector3, color: Color, time := 0.45, width := 0.03) -> void:
	var end := Time.get_ticks_msec() + int(time * 1000)
	flash(b, color, 7.0, time)
	while Time.get_ticks_msec() < end:
		var pts := [a]
		for i in range(1, 8):
			pts.append(a.lerp(b, i / 8.0) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.28)
		pts.append(b)
		for i in pts.size() - 1:
			line(pts[i], pts[i + 1], color, width, 0.09)
		if randf() < 0.7:
			var k: Vector3 = pts[randi_range(2, 6)]
			line(k, k + Vector3(randf_range(-1, 1), randf_range(-1, 0.6), randf_range(-1, 1)), color, width * 0.6, 0.09)
		await _wait(0.05)


func lob(a: Vector3, b: Vector3, mesh: Mesh, color: Color, time := 0.45, high := 1.6) -> void:
	var m := Kit.add(self, mesh, Kit.glow(color, 1.6))
	var t := create_tween()
	t.tween_method(func(k: float):
		m.global_position = a.lerp(b, k) + Vector3(0, sin(k * PI) * high, 0)
		m.rotation = Vector3(k * 9, k * 5, 0), 0.0, 1.0, time)
	await t.finished
	m.queue_free()


## The part of an attack between the attacker's motion and the hit landing.
func travel(fx: String, a: Vector3, b: Vector3, color: Color, big := false) -> void:
	match fx:
		"tracer":
			flash(a, Color("ffd9a0"), 5, 0.12, 4)
			burst(a, Color("ffd9a0"), 8, 3, 0.03, 0.2, 0, (b - a).normalized(), 25)
			line(a, b, Color("fff0c8"), 0.022, 0.2)
			Sfx.play("shot", randf_range(0.95, 1.05))
			await _wait(0.06)
		"staples":
			for i in 5:
				line(a, b + Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.4), randf_range(-0.3, 0.3)), Color("dfe8f8"), 0.014, 0.14)
				Sfx.play("blip", 1.6 + i * 0.1)
				await _wait(0.05)
		"arc":
			Sfx.play("arc", randf_range(0.9, 1.1))
			lightning(a, b, color, 0.42)
			await _wait(0.16)
		"fire":
			Sfx.play("fire")
			for i in 7:
				burst(a, [Color("ffb03a"), Color("ff6a2a"), Color("ffe08a")][i % 3], 8, a.distance_to(b) * 2.4, 0.13, 0.42, 1.0, (b - a).normalized(), 7)
				await _wait(0.035)
			await _wait(0.12)
		"acid":
			await lob(a, b, Kit.tube(0.05, 0.09, 0.2), color, 0.42)
			Sfx.play("acid")
		"paper":
			for i in 5:
				lob(a, b + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.5), randf_range(-0.4, 0.4)), Kit.box(0.24, 0.32, 0.01), Color("efe6cc"), 0.4 + i * 0.05, 0.7)
			await _wait(0.45)
		"sonic":
			Sfx.play("sonic", randf_range(0.9, 1.1))
			for i in 5:
				_wave(a, b, color, 0.26 + i * 0.03)
				await _wait(0.05)
			await _wait(0.14)
		"shards":
			await lob(a, b, Kit.box(1.0, 1.9, 0.12), Color("8a9ab4"), 0.4, 1.0)
			Sfx.play("clang")
		"wild":
			Sfx.play("show", 1.7, 0.5)
			for i in 6:
				lob(a, b, Kit.ball(0.1), [Color("ff8a4a"), Color("7fd8ff"), Color("d08bff"), Color("b0e85a")][i % 4], 0.35 + i * 0.03, randf_range(-1.2, 2.2))
			await _wait(0.42)
		"gust":
			Sfx.play("gust")
			for i in 6:
				burst(a + Vector3(0, randf_range(-0.6, 1.0), randf_range(-1, 1)), Color(color, 0.8), 14, 13, 0.05, 0.6, 0, (b - a).normalized(), 9, Kit.box(0.34, 0.015, 0.015))
			await _wait(0.35)
		"beam":
			Sfx.play("shot", 0.6)
			flash(a, color, 12, 0.6, 12)
			line(a, a + (b - a) * 3.0, Color.WHITE, 0.09, 0.7)
			line(a, a + (b - a) * 3.0, color, 0.26, 0.9)
			for i in 6:
				ring(a.lerp(b, i / 6.0), color, 0.9, 0.6, Vector3(0, 0, 90), 0.03)
			await _wait(0.12)
		"storm":
			for i in 5:
				Sfx.play("arc", 0.8 + i * 0.06, 0.7)
				var p := b + Vector3(randf_range(-0.8, 0.8), -0.9, randf_range(-0.8, 0.8))
				lightning(p + Vector3(randf_range(-0.6, 0.6), 7, 0), p, color, 0.22, 0.045)
				await _wait(0.07)
		"mark":
			Sfx.play("scan", 1.4)
		_:
			pass


func _wave(a: Vector3, b: Vector3, color: Color, time: float) -> void:
	var m := Kit.add(self, Kit.ring(0.3, 0.02), _fade_mat(color))
	m.global_basis = _along(b - a)
	var t := create_tween()
	t.tween_method(func(k: float):
		m.global_position = a.lerp(b, k)
		m.scale = Vector3.ONE * (0.4 + k * 1.7), 0.0, 1.0, time)
	t.tween_callback(m.queue_free)


## The hit itself.
func impact(fx: String, at: Vector3, color: Color, crit := false, blocked := false) -> void:
	var k := 1.7 if crit else 1.0
	flash(at, color, 7.0 * k, 0.28)
	burst(at, color, int(20 * k), 5.5 * k, 0.065, 0.55)
	match fx:
		"slam", "quake":
			Sfx.play("hit", randf_range(0.85, 1.0))
			ring(Vector3(at.x, 0.06, at.z), Color("ffd9a0"), 2.6 * k, 0.5)
			burst(Vector3(at.x, 0.1, at.z), Color("8a8078"), 16, 4.5, 0.1, 0.7)
			shake.emit(0.32 * k)
			if fx == "quake":
				Sfx.play("boom", randf_range(0.9, 1.1), 0.8)
				for i in 5:
					_spike(at + Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9)))
		"sonic":
			for i in 3: ring(at, color, 1.6 + i * 0.7, 0.45 + i * 0.12, Vector3(90, 0, 30 * i), 0.025)
			shake.emit(0.14 * k)
		"acid":
			burst(at, color, 26, 3.4, 0.09, 0.9, -5)
			shake.emit(0.08 * k)
		"fire":
			burst(at, Color("ffb03a"), 26, 2.6, 0.16, 0.7, 4)
			shake.emit(0.12 * k)
		"beam":
			Sfx.play("boom")
			ring(at, color, 5, 0.8, Vector3(0, 0, 90), 0.06)
			burst(at, Color.WHITE, 50, 12, 0.08, 0.9)
			shake.emit(0.6)
		_:
			Sfx.play("hit", randf_range(1.0, 1.25), 0.8)
			shake.emit(0.13 * k)
	if blocked:
		Sfx.play("clang", randf_range(0.95, 1.15), 0.6)


func _spike(at: Vector3) -> void:
	var m := Kit.add(self, Kit.loft([[0, 0.3, 0.3], [0.6, 0.22, 0.24], [1.4, 0.04, 0.05]], 6), Kit.mat(Color("6a6478")), Vector3.ZERO, Vector3(randf_range(-25, 25), randf() * 360, randf_range(-25, 25)))
	m.global_position = Vector3(at.x, -1.5, at.z)
	var t := create_tween()
	t.tween_property(m, "global_position:y", -0.1, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	t.tween_property(m, "global_position:y", -1.8, 0.4)
	t.tween_callback(m.queue_free)


func bless(at: Vector3, color: Color) -> void:
	flash(at + Vector3(0, 1, 0), color, 3.0, 0.7)
	ring(at + Vector3(0, 0.1, 0), color, 1.1, 0.7, Vector3.ZERO, 0.04)
	burst(at + Vector3(0, 0.2, 0), color, 26, 2.2, 0.055, 1.0, 1.6, Vector3.UP, 30)


func dome(at: Vector3, color: Color) -> void:
	var m := Kit.add(self, Kit.ball(1.0, 1.15, 1.0, 20), _fade_mat(color, 0.35))
	m.global_position = at + Vector3(0, 0.95, 0)
	var t := create_tween()
	t.tween_property(m, "scale", Vector3.ONE, 0.25).from(Vector3.ONE * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(m.material_override, "albedo_color:a", 0.0, 0.8)
	t.tween_callback(m.queue_free)


func shatter(at: Vector3, color: Color) -> void:
	Sfx.play("break")
	flash(at, color, 10, 0.5, 9)
	burst(at, color, 40, 8, 0.13, 0.9, -11, Vector3.UP, 180, Kit.loft([[0, 0.09, 0.02], [0.16, 0.01, 0.01]], 4))
	ring(at, Color.WHITE, 2.6, 0.5, Vector3(90, 0, 0), 0.03)
	shake.emit(0.35)


func number(at: Vector3, text: String, color: Color, size := 1.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UI.BOLD
	l.font_size = 96
	l.pixel_size = 0.0042 * size
	l.outline_size = 26
	l.outline_modulate = Color("0d0b16")
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	add_child(l)
	l.global_position = at + Vector3(randf_range(-0.2, 0.2), 0.4, 0.2)
	var t := create_tween()
	t.tween_property(l, "scale", Vector3.ONE, 0.16).from(Vector3.ONE * 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "global_position:y", l.global_position.y + 0.75, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)
