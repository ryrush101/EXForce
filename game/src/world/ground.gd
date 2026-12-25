class_name Ground
extends Node2D
## Draws floors, walls and water from a map's rows of characters.

const TILE := 32
const ROWS := ["deck", "grate", "lab", "wood", "bay", "hold", "moss", "water", "vault", "ship_wall", "ship_top", "vault_wall", "vault_top", "rock_wall", "rock_top"]
const FLOOR := {".": "deck", ",": "grate", "l": "lab", "_": "wood", "b": "bay", "=": "hold", "g": "moss", "w": "water", "v": "vault"}
const THEMES := {"ship": ["ship_wall", "ship_top", "8a9ab4"], "moor": ["rock_wall", "rock_top", "4f7a55"], "vault": ["vault_wall", "vault_top", "8a78c0"]}
var rows: Array
var theme: Array
var tiles: Texture2D = preload("res://art/tiles.png")
var water: Node2D
var _t := 0.0


func _init(r: Array, th: String) -> void:
	rows = r
	theme = THEMES[th]
	water = Node2D.new()
	water.draw.connect(_draw_water)
	add_child(water)


func at(x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return " "
	return rows[y][x]


func is_floor(x: int, y: int) -> bool: return FLOOR.has(at(x, y))
func is_open(x: int, y: int) -> bool: return FLOOR.has(at(x, y)) and at(x, y) != "w"


func _tile(node: Node2D, name: String, x: int, y: int, v: int, src := Rect2(0, 0, 32, 32), off := Vector2.ZERO) -> void:
	node.draw_texture_rect_region(tiles, Rect2(Vector2(x, y) * TILE + off, src.size), Rect2(Vector2(v * TILE, ROWS.find(name) * TILE) + src.position, src.size))


func _draw() -> void:
	var edge := Color(theme[2])
	for y in range(-6, rows.size() + 6):
		for x in range(-10, rows[0].length() + 10):
			var v := posmod(x * 7 + y * 13 + (x * y) % 5, 8)
			if is_floor(x, y):
				var kind: String = FLOOR[at(x, y)]
				if kind == "water":
					continue
				if kind == "moss":
					v = posmod(x + y * 3, 8)
				_tile(self, kind, x, y, v)
				if not is_floor(x, y - 1):
					for i in 4:
						draw_rect(Rect2(x * TILE, y * TILE + i * 3, TILE, 3), Color(0, 0, 0, 0.34 - i * 0.08))
				for s in [-1, 1]:
					if not is_floor(x + s, y):
						draw_rect(Rect2(x * TILE + (0 if s < 0 else 27), y * TILE, 5, TILE), Color(0, 0, 0, 0.16))
			elif is_floor(x, y + 1):
				_tile(self, theme[0], x, y, v)
				if not is_floor(x, y - 1):
					_tile(self, theme[0], x, y, v, Rect2(0, 10, 32, 5))
			elif is_floor(x, y + 2):
				_tile(self, theme[0], x, y, posmod(v + 2, 8), Rect2(0, 0, 32, 29))
				_tile(self, theme[0], x, y, posmod(v + 2, 8), Rect2(0, 12, 32, 5), Vector2(0, 27))
			else:
				_tile(self, theme[1], x, y, posmod(x, 8))
				if is_floor(x - 1, y) or is_floor(x - 1, y + 1) or is_floor(x - 1, y + 2):
					draw_rect(Rect2(x * TILE, y * TILE, 2, TILE), edge.darkened(0.35))
				if is_floor(x + 1, y) or is_floor(x + 1, y + 1) or is_floor(x + 1, y + 2):
					draw_rect(Rect2(x * TILE + 30, y * TILE, 2, TILE), edge.darkened(0.35))
				if is_floor(x, y - 1):
					draw_rect(Rect2(x * TILE, y * TILE, TILE, 3), edge.darkened(0.2))


func _process(delta: float) -> void:
	var before := int(_t * 7)
	_t += delta
	if int(_t * 7) != before:
		water.queue_redraw()


func _draw_water() -> void:
	var bank := Color("1c2c28")
	var foam := Color(0.62, 0.86, 0.84, 0.35 + 0.15 * sin(_t * 2.0))
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != "w":
				continue
			_tile(water, "water", x, y, int(_t * 7) % 8)
			var p := Vector2(x, y) * TILE
			for e in [[0, -1, Rect2(p, Vector2(32, 4)), Rect2(p + Vector2(0, 4), Vector2(32, 1))], [0, 1, Rect2(p + Vector2(0, 30), Vector2(32, 2)), Rect2(p + Vector2(0, 29), Vector2(32, 1))], [-1, 0, Rect2(p, Vector2(3, 32)), Rect2(p + Vector2(3, 0), Vector2(1, 32))], [1, 0, Rect2(p + Vector2(29, 0), Vector2(3, 32)), Rect2(p + Vector2(28, 0), Vector2(1, 32))]]:
				if at(x + e[0], y + e[1]) != "w":
					water.draw_rect(e[2], bank)
					water.draw_rect(e[3], foam)
