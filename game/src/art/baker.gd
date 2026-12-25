class_name Baker
extends Node
## Turns 3D models into pixel-art sprites: renders them tiny, then trims the palette and adds an outline.

const PX := 27.0            # pixels per model unit
const FW := 56
const FH := 68
const COLS := 10            # 8 walk frames, 2 idle frames
const FOOT := 58            # y of the feet inside a frame
var view: SubViewport
var cam: Camera3D


func _init() -> void:
	view = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("8a96c0")
	e.environment.ambient_light_energy = 0.55
	view.add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, -38, 0)
	l.light_energy = 1.25
	l.light_color = Color("fff2e0")
	view.add_child(l)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-38, 0, 0)
	cam.near = 0.1
	cam.far = 100
	view.add_child(cam)


func _shoot(w: int, h: int, focus: Vector3) -> Image:
	view.size = Vector2i(w, h)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = h / PX
	cam.position = focus + cam.basis.z * 30.0
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


static func _strip_outlines(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial:
			c.material_override.next_pass = null
		if c is Light3D:
			c.visible = false
		_strip_outlines(c)


## Fewer shades, crisp edges and a dark outline.
static func pixelate(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate()
	for y in h:
		for x in w:
			var c: Color = src.get_pixel(x, y)
			if c.a > 0.45:
				c.a = 1.0
				var v := maxf(c.v, 0.001)
				var q := ceilf(v * 11.0) / 11.0
				c = Color.from_hsv(c.h, roundf(minf(c.s * 1.08, 1.0) * 14.0) / 14.0, q, 1.0)
				img.set_pixel(x, y, c)
			else:
				var edge := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var p: Vector2i = Vector2i(x, y) + d
					if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h and src.get_pixelv(p).a > 0.45:
						edge = true
				img.set_pixel(x, y, Color("12101c") if edge else Color(0, 0, 0, 0))
	return img


## One row per facing (8, clockwise from south), eight walk frames then two idle frames.
func character(make: Callable) -> Image:
	var stepw := FW / PX
	var rigs := []
	for i in COLS:
		var r: Node3D = make.call()
		_strip_outlines(r)
		r.breathing = false
		r.position.x = (i - (COLS - 1) / 2.0) * stepw
		view.add_child(r)
		rigs.append(r)
	await get_tree().process_frame
	for i in COLS:
		if i < 8:
			rigs[i].walk_pose(i / 8.0)
		elif rigs[i] is Rig:
			var p: Dictionary = Rig.REST.duplicate()
			if i == 9:
				p.root = Vector3(0, -0.02, 0)
				p.chest = Vector3(3, 0, 0)
				p.lsh += Vector3(0, 0, 3)
				p.rsh += Vector3(0, 0, -3)
			rigs[i].pose = p
			rigs[i].apply(p)
		else:
			rigs[i].update_pose((i - 8) * 1.4)
	var sheet := Image.create_empty(FW * COLS, FH * 8, false, Image.FORMAT_RGBA8)
	for row in 8:
		for r in rigs:
			r.rotation_degrees.y = row * 45.0
		# Put the feet at the FOOT line.
		var up := cam.basis.y
		var img: Image = await _shoot(FW * COLS, FH, up * ((FOOT - FH / 2.0) / PX))
		sheet.blit_rect(img, Rect2i(0, 0, FW * COLS, FH), Vector2i(0, row * FH))
	for r in rigs:
		r.queue_free()
	return pixelate(sheet)


## Returns [cropped image, anchor offset from the image's top left to the model's origin].
func prop(node: Node3D) -> Array:
	_strip_outlines(node)
	view.add_child(node)
	var size := 160
	var img: Image = await _shoot(size, size, cam.basis.y * ((130 - size / 2.0) / PX))
	node.queue_free()
	img = pixelate(img)
	var used := img.get_used_rect()
	return [img.get_region(used), Vector2i(size / 2, 130) - used.position]
