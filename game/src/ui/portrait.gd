class_name Portrait
extends TextureRect
## A live, pixel-art close-up of a 3D character. They blink, breathe and talk.

var view := SubViewport.new()
var actor: Node3D
var cam := Camera3D.new()
var _key := ""


func _init(res := 104) -> void:
	view.size = Vector2i(res, res)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_DISABLED
	add_child(view)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size = Vector2(res, res) * 2
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("6a78b0")
	e.environment.ambient_light_energy = 0.55
	view.add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-34, -42, 0)
	l.light_color = Color("ffe8cc")
	l.light_energy = 1.15
	view.add_child(l)
	var r := DirectionalLight3D.new()
	r.rotation_degrees = Vector3(-10, 140, 0)
	r.light_color = Color("6fa8ff")
	r.light_energy = 0.9
	view.add_child(r)
	cam.fov = 26
	view.add_child(cam)


func _ready() -> void:
	texture = view.get_texture()


static func make(id: String) -> Node3D:
	if id == "hero":
		return Rig.new(Game.hero().get("look", {}).merged({"weapon": ""}, true))
	var sp: Dictionary = Content.data.speakers.get(id, {})
	if sp.has("rig"):
		return Machines.new(sp.rig)
	var look: Dictionary = Content.data.crew[sp.crew].look if sp.has("crew") else sp.get("look", {})
	return Rig.new(look.merged({"weapon": ""}, true))


func show_speaker(id: String) -> bool:
	var sp: Dictionary = Content.data.speakers.get(id, {})
	var has: bool = id == "hero" or sp.has("rig") or sp.has("crew") or sp.has("look")
	visible = has
	if not has or id == _key:
		return has
	_key = id
	if actor:
		actor.queue_free()
	actor = make(id)
	view.add_child(actor)
	actor.rotation_degrees.y = 14
	if actor is Rig:
		var y: float = 1.68 * actor.height
		cam.position = Vector3(0, y + 0.03, 1.75)
		cam.look_at_from_position(cam.position, Vector3(0, y - 0.03, 0))
	else:
		var big: float = {"ottoline": 1.35, "adjudicator": 1.75}.get(actor.kind, 1.3)
		cam.look_at_from_position(Vector3(0, big + 0.15, {"ottoline": 2.6, "adjudicator": 5.2}.get(actor.kind, 3.4)), Vector3(0, big, 0))
	return has


func set_talking(on: bool) -> void:
	if actor:
		actor.talking = on
