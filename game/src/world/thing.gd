class_name Thing
extends Node2D
## One entry from a map's entity list: scenery, a person, a chest, a door or an enemy.

static var _sheet: Texture2D
static var _atlas: Dictionary
var def: Dictionary
var kind: String
var actor: Actor
var sprite := ""
var cells := []          # tiles this blocks
var light := Color.TRANSPARENT
var seed_t := randf() * TAU
var path := []
var leg := 0
var pause := 0.0
var mode := "patrol"
var home := Vector2.ZERO
var _t := 0.0


func _init(d: Dictionary) -> void:
	def = d
	kind = d.type
	var w := int(d.get("w", 1))
	var h := int(d.get("h", 1))
	position = Vector2((float(d.x) + w / 2.0) * 32, (float(d.y) + h / 2.0) * 32 + 4)
	if d.get("wall", false):
		position.y = (float(d.y) + 1) * 32 + 2
	if kind == "gate":
		position.y = (float(d.y) + h) * 32 - (0 if h == 1 else 6)
	home = position
	if d.has("light"):
		light = Color(d.light)
	sprite = d.get("sprite", "")
	if kind in ["npc", "enemy", "boss"]:
		actor = Actor.new(load("res://art/ch_%s.png" % sprite))
		actor.hover = sprite in ["drone", "ottoline", "squall", "bailiff", "adjudicator"]
		actor.facing = int(d.get("face", 0))
		if kind == "boss":
			actor.scale = Vector2(2, 2)
		add_child(actor)
	elif kind == "chest":
		sprite = "chest_open" if Game.flag("chest_" + d.id) else "chest"
	if kind == "enemy":
		for p in d.path:
			path.append(Vector2(float(p[0]) + 0.5, float(p[1]) + 0.5) * 32)
	elif kind != "zone" and kind != "exit" and d.get("solid", true):
		for i in w:
			for j in h:
				cells.append(Vector2i(int(d.x) + i, int(d.y) + j))


static func atlas(id: String) -> Array:
	if _sheet == null:
		_sheet = load("res://art/props.png")
		_atlas = JSON.parse_string(FileAccess.get_file_as_string("res://art/props.json"))
	return _atlas.get(id, [])


func key() -> String: return def.get("id", "%s_%d_%d" % [kind, int(def.x), int(def.y)])


func focus() -> Vector2:
	var d := position
	if def.has("w") and int(def.w) > 1 and kind != "gate":
		return d
	return d


func _process(delta: float) -> void:
	_t += delta
	if sprite in ["tide", "chime_low", "chime_mid", "chime_high", "forge", "oven"]:
		queue_redraw()


func _draw() -> void:
	if actor or sprite == "":
		return
	var a := atlas(sprite)
	if a.is_empty():
		return
	var src := Rect2(a[0], a[1], a[2], a[3])
	var off := Vector2(-a[4], -a[5])
	if not def.get("wall", false) and kind != "gate" and kind != "exit":
		draw_set_transform(Vector2(0, 1), 0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, clampf(src.size.x * 0.42, 6, 30), Color(0, 0, 0, 0.26))
		draw_set_transform(Vector2.ZERO)
	if sprite == "tide":
		off.y += roundf(sin(_t * 1.3) * 3.0) - 4
		for i in 14:
			var p := fmod(_t * 0.25 + i / 14.0, 1.0)
			var ang := i * 2.4 + _t * 0.8
			draw_rect(Rect2((Vector2(cos(ang) * 34 * (1 - p), 8 - p * 58)).round(), Vector2(2, 2)), Color(0.5, 0.85, 1, 1 - p))
	var k := 1.0 + (0.12 * sin(_t * 9.0 + seed_t) if sprite in ["forge", "oven"] else 0.0)
	draw_texture_rect_region(Thing._sheet, Rect2(off, src.size), src, Color(k, k, k))
