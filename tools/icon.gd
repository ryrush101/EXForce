extends Node
# Renders the app icon from Ottoline's own model.
func _ready() -> void: _go.call_deferred()
func _go() -> void:
	var v := ModelView.new(Vector2(256, 256), 2.55, 1.35)
	add_child(v)
	v.actor = Machines.new("ottoline")
	v.view.add_child(v.actor)
	v.turn = -24
	v.view.get_child(3).visible = false
	for i in 20: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var m := v.view.get_texture().get_image()
	m.convert(Image.FORMAT_RGBA8)
	m.resize(256, 256)
	var out := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var q := (Vector2(x, y) - Vector2(127.5, 127.5)).abs() - Vector2(78, 78)
			var d := q.max(Vector2.ZERO).length() - 46
			var c := Color("1b2350").lerp(Color("5a1a3a"), y / 255.0).lerp(Color("ffcf7a"), clampf(0.55 - Vector2(x - 128, y - 120).length() / 200, 0, 1))
			c.a = clampf(0.5 - d, 0, 1)
			out.set_pixel(x, y, c)
	out.blend_rect(m, Rect2i(0, 0, 256, 256), Vector2i.ZERO)
	out.save_png("res://art/icon.png")
	get_tree().quit()
