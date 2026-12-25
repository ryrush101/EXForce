class_name LightMap
extends SubViewport
## Paints every nearby light into a small picture, which is then multiplied over the world.

const SIZE := Vector2i(320, 180)
static var _blob: GradientTexture2D
var painter := Node2D.new()
var ambient := Color.WHITE
var lights := []        # [position, colour, radius, strength]
var origin := Vector2.ZERO


func _init(c: Color) -> void:
	ambient = c
	size = SIZE
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	disable_3d = true
	add_child(painter)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	painter.material = m
	painter.draw.connect(_paint)


static func blob() -> Texture2D:
	if _blob == null:
		_blob = GradientTexture2D.new()
		_blob.width = 128
		_blob.height = 128
		_blob.fill = GradientTexture2D.FILL_RADIAL
		_blob.fill_from = Vector2(0.5, 0.5)
		_blob.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
		_blob.gradient = g
	return _blob


func refresh(top_left: Vector2, list: Array) -> void:
	origin = top_left
	lights = list
	painter.queue_redraw()


func _paint() -> void:
	painter.draw_rect(Rect2(Vector2.ZERO, SIZE), ambient)
	for l in lights:
		var p: Vector2 = (l[0] - origin) * 0.5
		var r: float = l[2] * 0.5
		if p.x < -r or p.y < -r or p.x > SIZE.x + r or p.y > SIZE.y + r:
			continue
		var c: Color = l[1]
		painter.draw_texture_rect(blob(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(c.r, c.g, c.b, l[3]))
