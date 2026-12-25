class_name ModelView
extends SubViewportContainer
## A turntable showing one character in full 3D.

var view := SubViewport.new()
var actor: Node3D
var cam := Camera3D.new()
var turn := 18.0
var spin := 0.0


func _init(px: Vector2, dist := 4.6, eye := 1.15) -> void:
	custom_minimum_size = px
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("5a68a0")
	e.environment.ambient_light_energy = 0.55
	view.add_child(e)
	for l in [[Vector3(-40, -38, 0), "ffe8cc", 1.2], [Vector3(-12, 145, 0), "6fa8ff", 1.1]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = Color(l[1])
		d.light_energy = l[2]
		view.add_child(d)
	var disc := Kit.add(Node3D.new(), Kit.loft([[-0.08, 0.9, 0.9], [0, 0.85, 0.85]], 32), Kit.mat(Color("3a4468"), {"gloss": 0.7}))
	view.add_child(disc.get_parent())
	cam.fov = 30
	cam.position = Vector3(0, eye + 0.35, dist)
	view.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, eye - 0.1, 0))


func show_look(look: Dictionary) -> void:
	if actor: actor.queue_free()
	actor = Rig.new(look)
	view.add_child(actor)


func _process(delta: float) -> void:
	turn += spin * delta
	if actor: actor.rotation_degrees.y = turn


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn += e.relative.x * 0.7
