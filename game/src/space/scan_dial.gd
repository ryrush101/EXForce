class_name ScanDial
extends PanelContainer
## Tune a noisy wave until it runs clean, then lock it in. Better tuning adds more to the roll.

signal locked(quality: int)
signal sweep(at: float)
var color: Color
var target: float
var value := randf()
var scope := Control.new()
var head := UI.label("", 18, UI.TEXT, UI.BOLD)
var _t := 0.0
var _done := false


func _init(title: String, c: Color, tune: float, dc: int) -> void:
	color = c
	target = clampf(tune + randf_range(-0.12, 0.12), 0.06, 0.94)
	while absf(value - target) < 0.2: value = randf()
	add_theme_stylebox_override("panel", UI.box(Color("0d1122f5"), c, 2, 6, 14))
	var v := UI.vbox(10)
	add_child(v)
	v.add_child(UI.label("%s band     target number %d" % [title, dc], 20, c, UI.BOLD))
	scope.custom_minimum_size = Vector2(370, 170)
	scope.draw.connect(_scope)
	scope.clip_contents = true
	v.add_child(scope)
	v.add_child(head)
	v.add_child(UI.label("Hold left or right, or drag the dial.\nEnter or click Lock when the wave runs clean.", 15, UI.DIM))
	var b := UI.button("Lock signal", lock)
	b.focus_mode = Control.FOCUS_NONE
	v.add_child(b)
	scope.gui_input.connect(func(e): if e is InputEventMouse and e.button_mask & MOUSE_BUTTON_MASK_LEFT: value = clampf(e.position.x / scope.size.x, 0, 1))


## 0 to 6: how close the dial is to the true signal.
func quality() -> int:
	return int(round(6.0 * clampf(1.0 - (absf(value - target) - 0.012) / 0.22, 0, 1)))


func _process(delta: float) -> void:
	if _done: return
	_t += delta
	var move := Input.get_axis("left", "right")
	value = clampf(value + move * delta * (0.32 if not Input.is_key_pressed(KEY_SHIFT) else 0.1), 0, 1)
	sweep.emit(fmod(_t * 0.5, 1.0))
	var q := quality()
	head.text = "Tuning bonus  +%d" % q
	head.add_theme_color_override("font_color", UI.GOOD if q >= 5 else (UI.GOLD if q >= 2 else UI.DIM))
	if int(_t * 4) != int((_t - delta) * 4): Sfx.play("blip", 0.6 + q * 0.12, 0.15 + q * 0.05)
	scope.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		lock()


func lock() -> void:
	if _done: return
	_done = true
	locked.emit(quality())


func _scope() -> void:
	var s := scope.size
	scope.draw_rect(Rect2(Vector2.ZERO, s), Color("060a16"))
	for i in 9: scope.draw_line(Vector2(i * s.x / 8, 0), Vector2(i * s.x / 8, s.y), Color("1c2844"))
	for i in 5: scope.draw_line(Vector2(0, i * s.y / 4), Vector2(s.x, i * s.y / 4), Color("1c2844"))
	var clean := 1.0 - clampf(absf(value - target) / 0.24, 0, 1)
	var f := 0.035 + value * 0.07
	var pts := PackedVector2Array()
	for x in range(0, int(s.x), 4):
		var y := sin(x * f + _t * 5) * 44 * (0.35 + 0.65 * clean)
		y += randf_range(-1, 1) * 46 * (1 - clean)
		pts.append(Vector2(x, roundf((s.y * 0.45 + y) / 3) * 3))
	scope.draw_polyline(pts, Color(color, 0.25), 7)
	scope.draw_polyline(pts, color, 2)
	scope.draw_rect(Rect2(0, s.y - 14, s.x, 14), Color("141d36"))
	scope.draw_rect(Rect2(value * s.x - 3, s.y - 20, 6, 20), UI.GOLD)
