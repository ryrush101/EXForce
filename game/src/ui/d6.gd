class_name D6
extends Control
## A small six-sided die that rattles before it settles.

const PIPS := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
var value := 1
var tilt := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(38, 38)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func roll(to: int, time := 0.6) -> void:
	var t := 0.0
	while t < time and is_inside_tree():
		value = randi_range(1, 6)
		tilt = randf_range(-0.5, 0.5)
		queue_redraw()
		await get_tree().create_timer(0.06).timeout
		t += 0.06
	value = to
	tilt = 0
	queue_redraw()


func _draw() -> void:
	draw_set_transform(size / 2, tilt)
	draw_style_box(UI.box(Color("a8283c"), Color("ffb0a0"), 1, 7, 0), Rect2(-17, -17, 34, 34))
	for p in PIPS[value]:
		draw_circle(Vector2(p % 3 - 1, p / 3 - 1) * 9.5, 3.4, Color("fff4e0"))
