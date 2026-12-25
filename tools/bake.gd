extends Node
# Bakes every sprite the overworld needs into game/art.
func _ready() -> void: _go.call_deferred()
func _go() -> void:
	var b := Baker.new(); add_child(b)
	for k in ["bao", "wren", "idris"]:
		(await b.character(func(): return Rig.new(Content.data.crew[k].look.merged({"weapon": ""}, true)))).save_png("res://art/ch_%s.png" % k)
	(await b.character(func(): return Rig.new(Content.data.speakers.thackeray.look))).save_png("res://art/ch_thackeray.png")
	for k in ["ottoline", "drone", "bailiff", "squall", "adjudicator"]:
		(await b.character(func(): var m := Machines.new(k); (m as Node3D).scale = Vector3.ONE * (0.72 if k != "adjudicator" else 0.8); return m)).save_png("res://art/ch_%s.png" % k)
	var atlas := Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8); var idx := {}; var x := 0; var y := 0; var rowh := 0
	for id in Props.NAMES:
		var r: Array = await b.prop(Props.build(id)); var im: Image = r[0]
		if x + im.get_width() > 1024: x = 0; y += rowh + 1; rowh = 0
		atlas.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
		idx[id] = [x, y, im.get_width(), im.get_height(), r[1].x, r[1].y]; x += im.get_width() + 1; rowh = maxi(rowh, im.get_height())
	atlas.crop(1024, y + rowh); atlas.save_png("res://art/props.png")
	var f := FileAccess.open("res://art/props.json", FileAccess.WRITE); f.store_string(JSON.stringify(idx)); f.close()
	print("baked"); get_tree().quit()
