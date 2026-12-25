class_name Actor
extends Node2D
## A walking sprite: eight facings, a soft shadow, and a faint reflection on polished floors.

var sheet: Texture2D
var facing := 0
var frame := 8.0
var moving := false
var speed := 0.0
var hover := false
var reflect := false
var tint := Color.WHITE
var bob := randf() * TAU
var alert := 0.0


func _init(tex: Texture2D) -> void:
	sheet = tex


func face(dir: Vector2) -> void:
	if dir.length() > 0.01:
		# Row 0 faces the camera, and rows turn toward screen right.
		facing = posmod(int(round(rad_to_deg(atan2(dir.x, dir.y)) / 45.0)), 8)


func _process(delta: float) -> void:
	bob += delta
	alert = maxf(0, alert - delta)
	if moving or hover:
		frame = fmod(frame, 8.0) + delta * (maxf(speed, 60.0) / 10.5 if moving else 5.0)
		frame = fmod(frame, 8.0)
	else:
		frame = 8.0 + fmod(bob * 1.1, 2.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 0), 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.32))
	var src := Rect2(int(frame) * Baker.FW, facing * Baker.FH, Baker.FW, Baker.FH)
	if reflect:
		draw_set_transform(Vector2(0, 2), 0, Vector2(1, -0.8))
		draw_texture_rect_region(sheet, Rect2(-Baker.FW / 2.0, -Baker.FOOT, Baker.FW, Baker.FH), src, Color(0.6, 0.75, 1.0, 0.13))
	var lift := roundf(sin(bob * 2.4) * 2.0) - 3.0 if hover else 0.0
	draw_set_transform(Vector2(0, lift))
	draw_texture_rect_region(sheet, Rect2(-Baker.FW / 2.0, -Baker.FOOT, Baker.FW, Baker.FH), src, tint)
	if alert > 0:
		draw_rect(Rect2(-2, -64, 4, 9), Color("ffc65a"))
		draw_rect(Rect2(-2, -53, 4, 4), Color("ffc65a"))
