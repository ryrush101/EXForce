class_name Kit
## Builds every 3D model in the game out of lofted shapes, so no model files are needed.
## A loft is a stack of rounded cross-sections: [height, half-width, half-depth, x-offset, z-offset].

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
static var _meshes := {}
static var _outline: ShaderMaterial


static func mat(color: Color, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("gloss", o.get("gloss", 0.25))
	m.set_shader_parameter("rim", o.get("rim", 0.35))
	m.set_shader_parameter("grime", o.get("grime", 0.12))
	if o.has("glow"):
		m.set_shader_parameter("emission", o.get("glow_color", color))
		m.set_shader_parameter("glow", o.glow)
	if o.get("outline", true):
		if _outline == null:
			_outline = ShaderMaterial.new()
			_outline.shader = OUTLINE
		m.next_pass = _outline
	return m


static func glow(color: Color, power := 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = power
	return m


static func loft(rings: Array, sides := 14, square := 2.0) -> ArrayMesh:
	var key := str(rings, sides, square)
	if _meshes.has(key):
		return _meshes[key]
	var pts := PackedVector3Array()
	for r in rings:
		var cx: float = r[3] if r.size() > 3 else 0.0
		var cz: float = r[4] if r.size() > 4 else 0.0
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var c := cos(a)
			var s := sin(a)
			var k := pow(pow(absf(c), square) + pow(absf(s), square), -1.0 / square)
			pts.append(Vector3(cx + c * k * r[1], r[0], cz + s * k * r[2]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pts:
		st.add_vertex(p)
	for y in rings.size() - 1:
		for i in sides:
			var a := y * sides + i
			var b := y * sides + (i + 1) % sides
			var c := a + sides
			var d := b + sides
			for v in [a, b, c, b, d, c]:
				st.add_index(v)
	for i in range(1, sides - 1):
		for v in [0, i + 1, i]:
			st.add_index(v)
		var o := (rings.size() - 1) * sides
		for v in [o, o + i, o + i + 1]:
			st.add_index(v)
	st.generate_normals()
	var m := st.commit()
	_meshes[key] = m
	return m


static func ball(rx: float, ry := -1.0, rz := -1.0, sides := 14) -> ArrayMesh:
	if ry < 0: ry = rx
	if rz < 0: rz = rx
	var rings := []
	for i in 9:
		var a := PI * i / 8.0
		var k := maxf(sin(a), 0.02)
		rings.append([-cos(a) * ry, rx * k, rz * k])
	return loft(rings, sides)


## Rounded box centred on the origin.
static func box(w: float, h: float, d: float, bevel := 0.18) -> ArrayMesh:
	var x := w / 2
	var y := h / 2
	var z := d / 2
	var b := minf(minf(x, y), z) * bevel * 2.0
	return loft([[-y, x - b, z - b], [-y + b, x, z], [y - b, x, z], [y, x - b, z - b]], 16, 7.0)


static func tube(r0: float, r1: float, length: float, sides := 12) -> ArrayMesh:
	var b := minf(minf(r0, r1), length) * 0.25
	return loft([[-length / 2, r0 - b, r0 - b], [-length / 2 + b, r0, r0], [length / 2 - b, r1, r1], [length / 2, r1 - b, r1 - b]], sides)


static func limb(r0: float, r1: float, length: float) -> ArrayMesh:
	# Hangs down from the joint at the origin.
	return loft([[-length - r1 * 0.7, r1 * 0.3, r1 * 0.3], [-length - r1 * 0.35, r1 * 0.85, r1 * 0.85], [-length, r1, r1],
		[-length * 0.45, lerpf(r0, r1, 0.4) * 1.04, lerpf(r0, r1, 0.4) * 1.04], [0, r0, r0], [r0 * 0.6, r0 * 0.75, r0 * 0.75], [r0 * 0.9, r0 * 0.25, r0 * 0.25]], 12)


static func ring(radius: float, thick: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = 28
	t.ring_segments = 8
	return t


static func add(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func node(parent: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	return n
