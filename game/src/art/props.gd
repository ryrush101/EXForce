class_name Props
## Scenery models. Used live on the 3D stage, and baked into pixel sprites for the overworld.

const NAMES := ["helm", "console", "chair", "plaque", "bench", "tank", "shelf", "crate", "oven", "counter", "table", "stool", "plant", "bunk", "locker", "locker_glow", "lamp", "chalk", "anvil", "forge", "rack", "bed", "barrel",
	"stalk", "stalk2", "rock", "fern", "pillar", "pod", "stone", "cache", "chest", "chest_open", "gate", "chime_low", "chime_mid", "chime_high", "tone_door", "wood_door", "opera_seat", "rail", "rubble", "tide", "exit"]
static var _n: Node3D


static func c(hex: String, o := {}) -> Material: return Kit.mat(Color(hex), o)
static func g(hex: String, p := 2.0) -> Material: return Kit.glow(Color(hex), p)
static func b(w: float, h: float, d: float, m: Material, x := 0.0, y := 0.0, z := 0.0, r := Vector3.ZERO) -> MeshInstance3D: return Kit.add(_n, Kit.box(w, h, d), m, Vector3(x, y, z), r)
static func t(r0: float, r1: float, l: float, m: Material, x := 0.0, y := 0.0, z := 0.0, r := Vector3.ZERO) -> MeshInstance3D: return Kit.add(_n, Kit.tube(r0, r1, l), m, Vector3(x, y, z), r)
static func o(r: float, m: Material, x := 0.0, y := 0.0, z := 0.0, s := Vector3.ONE) -> MeshInstance3D: return Kit.add(_n, Kit.ball(r), m, Vector3(x, y, z), Vector3.ZERO, s)


static func _lid(shut: bool) -> void:
	if shut:
		b(0.88, 0.22, 0.58, c("5a6c90"), 0, 0.55, 0)
		b(0.14, 0.16, 0.05, g("ffc65a", 1.8), 0, 0.46, 0.3)
	else:
		b(0.88, 0.5, 0.12, c("5a6c90"), 0, 0.7, -0.28)
		b(0.74, 0.02, 0.44, c("12141e"), 0, 0.46, 0)


static func build(id: String) -> Node3D:
	_n = Node3D.new()
	var steel := c("6f7c90", {"gloss": 0.6})
	var dark := c("2e3444", {"gloss": 0.4})
	var warm := c("8a5a34")
	var brass := c("d79a3c", {"gloss": 0.8})
	var white := c("d8dce4")
	var bark := c("4a4438")
	var moss := c("4f7a55", {"grime": 0.3})
	var stone := c("5a6470", {"grime": 0.3})
	var alien := c("4a4a6e", {"gloss": 0.6, "grime": 0.2})
	match id:
		"helm":
			b(3.0, 0.6, 0.6, dark, 0, 0.3, 0)
			b(2.9, 0.1, 0.75, steel, 0, 0.68, 0.05, Vector3(14, 0, 0))
			for i in 7: b(0.3, 0.03, 0.2, g(["7fe0ff", "ffc65a", "7fe0ff", "ff7a6a", "7fe0ff", "8fe08a", "ffc65a"][i], 1.6), -1.2 + i * 0.4, 0.76, 0.05, Vector3(14, 0, 0))
			Kit.add(_n, Kit.ring(0.3, 0.035), brass, Vector3(0, 0.95, 0.42), Vector3(60, 0, 0))
			for i in 3:
				var spoke := t(0.02, 0.02, 0.72, brass, 0, 0.95, 0.42, Vector3(60, 0, 0))
				spoke.rotate_object_local(Vector3.UP, i * PI / 3)
				spoke.rotate_object_local(Vector3.RIGHT, PI / 2)
		"console":
			b(0.95, 0.75, 0.5, dark, 0, 0.38, 0); b(0.9, 0.08, 0.5, steel, 0, 0.8, 0.05, Vector3(20, 0, 0)); b(0.85, 0.5, 0.08, dark, 0, 1.12, -0.18)
			b(0.72, 0.38, 0.03, g("5fc8e8", 1.0), 0, 1.12, -0.13)
			for i in 4: b(0.5 - i * 0.09, 0.025, 0.02, g("d8f8ff", 1.6), -0.08, 1.24 - i * 0.08, -0.11)
			for i in 5: b(0.08, 0.03, 0.08, g(["ff7a6a", "ffc65a", "8fe08a", "ffc65a", "7fe0ff"][i], 1.5), -0.3 + i * 0.15, 0.86, 0.1, Vector3(20, 0, 0))
		"chair":
			t(0.25, 0.2, 0.08, dark, 0, 0.05, 0)
			t(0.06, 0.06, 0.3, steel, 0, 0.22, 0)
			b(0.55, 0.14, 0.5, c("7a2f3a"), 0, 0.45, 0)
			b(0.52, 0.6, 0.13, c("7a2f3a"), 0, 0.8, 0.24)
			b(0.08, 0.1, 0.4, dark, 0.3, 0.6, 0)
			b(0.08, 0.1, 0.4, dark, -0.3, 0.6, 0)
		"plaque":
			b(0.8, 0.4, 0.05, brass, 0, 1.3, 0)
			for i in 3: b(0.5 - i * 0.1, 0.03, 0.02, dark, 0, 1.4 - i * 0.09, 0.03)
		"bench":
			b(2.1, 0.08, 0.7, white, 0, 0.8, 0); b(2.0, 0.7, 0.55, steel, 0, 0.4, 0)
			for i in 3: b(0.5, 0.18, 0.03, dark, -0.65 + i * 0.65, 0.55, 0.29)
			t(0.12, 0.05, 0.25, g("b0ff6a", 1.2), -0.7, 0.97, 0); t(0.09, 0.09, 0.3, g("d08bff", 1.2), -0.35, 1.0, -0.1); b(0.35, 0.3, 0.3, dark, 0.25, 1.0, -0.05); b(0.24, 0.18, 0.03, g("7fe0ff", 1.2), 0.25, 1.02, 0.11); t(0.03, 0.03, 0.4, brass, 0.75, 1.02, 0); t(0.06, 0.1, 0.12, brass, 0.75, 1.24, 0.06, Vector3(50, 0, 0))
		"tank":
			t(0.42, 0.42, 0.18, dark, 0, 0.1, 0)
			t(0.42, 0.42, 0.18, dark, 0, 1.55, 0)
			t(0.36, 0.36, 1.3, g("4fb0d8", 0.7), 0, 0.82, 0)
			o(0.16, g("c8ffe8", 1.6), 0.02, 0.8, 0.26)
			t(0.03, 0.06, 0.4, g("a8f0d8", 1.2), 0.03, 0.55, 0.28)
			for x in [-0.36, 0.36]: b(0.05, 1.4, 0.05, steel, x, 0.82, 0.14)
		"shelf":
			b(1.0, 1.5, 0.35, dark, 0, 0.75, 0)
			for i in 3:
				b(0.9, 0.36, 0.2, c("1c2030"), 0, 0.34 + i * 0.46, 0.09)
				for k in 5: b(0.11, 0.2 + 0.04 * ((i * 3 + k) % 3), 0.14, c(["c8584a", "4a8a9a", "d8a84a", "6a9a5a", "8a6aa8"][(i * 2 + k) % 5]), -0.34 + k * 0.17, 0.3 + i * 0.46, 0.13)
		"crate":
			b(0.9, 0.8, 0.8, c("8a6a42", {"grime": 0.25}), 0, 0.4, 0)
			b(0.95, 0.1, 0.85, c("5a4228"), 0, 0.12, 0)
			b(0.95, 0.1, 0.85, c("5a4228"), 0, 0.7, 0)
			b(0.4, 0.2, 0.02, white, 0, 0.42, 0.41)
		"barrel":
			t(0.36, 0.36, 0.9, c("4a7a8a"), 0, 0.45, 0)
			for y in [0.2, 0.7]: Kit.add(_n, Kit.ring(0.36, 0.03), dark, Vector3(0, y, 0))
			b(0.25, 0.25, 0.02, g("ffc65a", 0.8), 0, 0.46, 0.36)
		"oven":
			b(2.1, 1.0, 0.7, dark, 0, 0.5, 0)
			b(0.8, 0.5, 0.04, g("ff9a4a", 1.4), -0.45, 0.45, 0.36)
			b(0.9, 0.06, 0.06, steel, -0.45, 0.78, 0.4)
			b(2.0, 0.08, 0.7, steel, 0, 1.03, 0)
			o(0.32, c("c8843c"), 0.5, 1.2, 0.05, Vector3(1.2, 0.7, 0.8))
			t(0.2, 0.2, 0.3, steel, -0.5, 1.2, -0.05)
			t(0.15, 0.15, 0.8, steel, -0.8, 1.5, -0.2)
		"counter":
			b(2.1, 0.85, 0.65, warm, 0, 0.43, 0)
			b(2.15, 0.09, 0.72, white, 0, 0.88, 0)
			t(0.18, 0.14, 0.14, c("c8584a"), -0.6, 1.0, 0)
			o(0.12, c("d8a84a"), 0.3, 1.0, 0.05)
			o(0.12, c("d8a84a"), 0.5, 1.0, -0.05)
			b(0.3, 0.05, 0.2, warm, 0.05, 0.95, 0.1)
		"table":
			b(2.1, 0.1, 1.0, warm, 0, 0.72, 0)
			for x in [-0.9, 0.9]: b(0.1, 0.7, 0.8, c("5a3a22"), x, 0.35, 0)
			t(0.1, 0.08, 0.12, white, -0.5, 0.83, 0.1)
			t(0.16, 0.16, 0.03, white, 0.4, 0.79, -0.05)
			o(0.1, c("c8843c"), 0.4, 0.85, -0.05)
		"stool":
			t(0.22, 0.22, 0.1, c("c8584a"), 0, 0.48, 0)
			t(0.05, 0.05, 0.42, steel, 0, 0.22, 0)
			t(0.2, 0.18, 0.05, dark, 0, 0.03, 0)
		"plant":
			t(0.22, 0.3, 0.4, c("a85a3a"), 0, 0.2, 0)
			for i in 9: Kit.add(_n, Kit.loft([[0, 0.03, 0.02], [0.3, 0.11, 0.03], [0.65, 0.09, 0.02, 0, 0.05], [0.85, 0.01, 0.01, 0, 0.14]], 8), c("4f9a5a" if i % 2 else "3a7a4a"), Vector3(0, 0.38, 0), Vector3(20 + (i % 3) * 16, i * 41, 0))
		"bunk":
			b(2.1, 0.35, 0.9, steel, 0, 0.18, 0)
			b(2.0, 0.16, 0.84, c("4a6a9a"), 0, 0.43, 0)
			b(0.4, 0.14, 0.6, white, -0.75, 0.55, 0)
			b(1.2, 0.05, 0.86, c("d8a84a"), 0.4, 0.51, 0)
			b(0.08, 0.8, 0.9, dark, -1.05, 0.4, 0)
		"locker", "locker_glow":
			b(0.85, 1.6, 0.5, c("5a7a8a"), 0, 0.8, 0)
			b(0.02, 1.5, 0.02, dark, 0, 0.8, 0.26)
			for x in [-0.2, 0.2]: for i in 3: b(0.24, 0.03, 0.02, dark, x, 1.35 - i * 0.08, 0.26)
			b(0.05, 0.16, 0.05, brass, 0.07, 0.8, 0.27)
			if id == "locker_glow": b(0.3, 0.12, 0.02, g("ffc65a", 2.0), -0.2, 1.02, 0.27)
		"lamp":
			t(0.2, 0.16, 0.06, dark, 0, 0.03, 0)
			t(0.035, 0.035, 1.3, dark, 0, 0.7, 0)
			t(0.18, 0.08, 0.22, brass, 0, 1.4, 0)
			o(0.12, g("ffe0a0", 2.5), 0, 1.3, 0)
		"chalk":
			for i in 4: b(0.9 - i * 0.12, 0.04, 0.02, g("d8e0e8", 0.5), 0, 1.5 - i * 0.12, 0, Vector3(0, 0, 2))
			b(0.05, 0.3, 0.02, g("d8e0e8", 0.5), 0, 0.95, 0)
			b(0.16, 0.04, 0.02, g("d8e0e8", 0.5), 0.05, 0.85, 0, Vector3(0, 0, 45))
			b(0.16, 0.04, 0.02, g("d8e0e8", 0.5), -0.05, 0.85, 0, Vector3(0, 0, -45))
		"anvil":
			b(0.6, 0.35, 0.5, warm, 0, 0.18, 0)
			b(0.35, 0.25, 0.3, dark, 0, 0.45, 0)
			b(0.95, 0.2, 0.36, steel, 0, 0.65, 0)
			Kit.add(_n, Kit.loft([[0, 0.1, 0.13], [0.35, 0.02, 0.03]], 10), steel, Vector3(0.45, 0.67, 0), Vector3(0, 0, -90))
			b(0.4, 0.04, 0.08, g("ff8a3a", 2.5), -0.1, 0.78, 0)
		"forge":
			b(1.9, 0.9, 0.9, c("6a4a42", {"grime": 0.35}), 0, 0.45, 0)
			b(1.1, 0.4, 0.1, g("ff7a2a", 2.2), 0, 0.5, 0.42)
			b(1.0, 0.9, 0.7, dark, 0, 1.3, -0.05)
			t(0.22, 0.22, 0.8, dark, 0, 2.0, -0.1)
		"rack":
			b(1.9, 1.3, 0.12, warm, 0, 0.8, 0)
			for i in 4:
				t(0.03, 0.03, 0.9, steel, -0.7 + i * 0.45, 0.85, 0.12, Vector3(0, 0, 6 - i * 4))
				b(0.22, 0.18, 0.14, steel if i % 2 else brass, -0.7 + i * 0.45, 1.25, 0.14)
		"bed":
			b(1.9, 0.12, 0.85, white, 0, 0.55, 0)
			b(1.8, 0.14, 0.78, c("8fd0c8"), 0, 0.66, 0)
			b(0.4, 0.12, 0.55, white, -0.65, 0.78, 0)
			for x in [-0.8, 0.8]: b(0.08, 0.5, 0.7, steel, x, 0.27, 0)
			b(0.05, 1.0, 0.05, steel, 0.95, 0.9, -0.35)
			b(0.35, 0.28, 0.06, g("7fe8b8", 1.2), 0.85, 1.4, -0.35)
		"stalk", "stalk2":
			var big := id == "stalk2"
			var h := 2.7 if big else 1.9
			Kit.add(_n, Kit.loft([[0, 0.2, 0.2], [0.15, 0.12, 0.12], [h * 0.5, 0.09, 0.09, 0.12, 0], [h, 0.06, 0.06, -0.05, 0]], 10), bark)
			for i in (3 if big else 2):
				var y := h - i * 0.75
				var r := 0.55 - i * 0.1
				Kit.add(_n, Kit.loft([[-0.05, r * 0.7, r * 0.7], [0.0, r, r], [0.12, r * 0.85, r * 0.85], [0.28, r * 0.4, r * 0.4], [0.33, 0.04, 0.04]], 14), c("6a8f7a" if i % 2 else "4a7a72", {"grime": 0.25}), Vector3(-0.05 + i * 0.1, y, 0))
				for k in 5: o(0.045, g("8ffad0" if not big else "8fd0ff", 2.2), -0.05 + i * 0.1 + cos(k * 1.26) * r * 0.75, y - 0.06, sin(k * 1.26) * r * 0.75)
		"rock":
			for i in 3: Kit.add(_n, Kit.loft([[0, 0.42, 0.36], [0.2, 0.45, 0.38], [0.42, 0.28, 0.24, 0.05, 0], [0.5, 0.1, 0.1, 0.05, 0]], 7), stone, Vector3([0, 0.36, -0.34][i], 0, [0, 0.12, 0.16][i]), Vector3(0, i * 70, 0), Vector3.ONE * [1.2, 0.65, 0.5][i])
			o(0.3, moss, 0, 0.5, 0, Vector3(1.1, 0.35, 0.9))
		"fern":
			for i in 7: Kit.add(_n, Kit.loft([[0, 0.02, 0.015], [0.2, 0.06, 0.015], [0.42, 0.04, 0.012, 0, 0.06], [0.52, 0.005, 0.005, 0, 0.12]], 6), moss if i % 2 else c("6a9a62"), Vector3.ZERO, Vector3(30 + (i % 3) * 14, i * 51, 0))
		"pillar":
			b(0.8, 0.2, 0.8, stone, 0, 0.1, 0)
			Kit.add(_n, Kit.loft([[0.2, 0.32, 0.32], [0.4, 0.27, 0.27], [1.7, 0.22, 0.22], [1.9, 0.32, 0.32], [2.05, 0.3, 0.3]], 8, 3.0), alien)
			for i in 4: b(0.06, 0.2, 0.02, g("d08bff", 2.0), 0, 0.6 + i * 0.3, 0.27 - i * 0.012, Vector3(0, 0, 45 if i % 2 else 0))
		"pod":
			Kit.add(_n, Kit.loft([[0.3, 0.7, 0.7], [0.45, 0.95, 0.95], [0.9, 0.9, 0.9], [1.5, 0.55, 0.55], [1.75, 0.2, 0.2]], 18), c("c8ccd4", {"grime": 0.25, "gloss": 0.6}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE)
			b(0.6, 0.8, 0.1, dark, 0, 0.85, 0.82, Vector3(-14, 0, 0)); b(0.36, 0.22, 0.05, g("ffd890", 1.8), 0, 1.0, 0.86, Vector3(-14, 0, 0)); Kit.add(_n, Kit.ring(0.93, 0.05), c("d8683a"), Vector3(0, 0.6, 0))
			for i in 3: b(0.12, 0.6, 0.12, dark, cos(i * 2.1 + 0.5) * 0.95, 0.25, sin(i * 2.1 + 0.5) * 0.95, Vector3(sin(i * 2.1 + 0.5) * 20, 0, -cos(i * 2.1 + 0.5) * 20))
		"stone":
			Kit.add(_n, Kit.loft([[0, 0.45, 0.28], [0.9, 0.4, 0.25], [1.6, 0.3, 0.2, 0.06, 0], [1.75, 0.15, 0.12, 0.08, 0]], 9, 3.0), stone)
			o(0.3, moss, 0.05, 1.66, 0, Vector3(1.1, 0.4, 0.8))
			b(0.5, 0.06, 0.03, g("d08bff", 2.4), 0, 0.8, 0.26)
			b(0.18, 0.06, 0.03, g("d08bff", 2.4), 0, 1.02, 0.25)
			b(0.33, 0.06, 0.03, g("d08bff", 2.4), 0, 1.24, 0.24)
		"cache":
			b(0.8, 0.6, 0.6, warm, 0, 0.35, 0)
			for i in 6: Kit.add(_n, Kit.ring(0.42, 0.045), bark if i % 2 else moss, Vector3(-0.25 + i * 0.1, 0.35, 0), Vector3(20 * i, 30 * i, 80))
			b(0.2, 0.14, 0.02, white, 0, 0.45, 0.36)
		"chest", "chest_open":
			b(0.85, 0.45, 0.55, c("4a5a7a"), 0, 0.23, 0)
			b(0.9, 0.06, 0.6, brass, 0, 0.42, 0)
			_lid(id == "chest")
		"gate", "exit":
			for x in [-0.9, 0.9]:
				b(0.45, 2.0, 0.5, alien, x, 1.0, 0)
				b(0.08, 1.2, 0.03, g("d08bff", 1.8), x, 1.0, 0.26)
			b(2.4, 0.45, 0.6, alien, 0, 2.15, 0); b(1.35, 1.9, 0.1, c("0a0a14", {"rim": 0.0}), 0, 0.95, -0.05); o(0.13, g("d08bff", 3.0), 0, 2.15, 0.3)
		"chime_low", "chime_mid", "chime_high":
			var k: float = {"chime_low": 1.0, "chime_mid": 0.75, "chime_high": 0.52}[id]
			b(0.7, 0.12, 0.5, stone, 0, 0.06, 0); for x in [-0.4, 0.4]: t(0.05, 0.05, 1.7, alien, x, 0.9, 0)
			t(0.05, 0.05, 0.95, alien, 0, 1.75, 0, Vector3(0, 0, 90)); t(0.13, 0.15, 1.4 * k, g({"chime_low": "5f7fff", "chime_mid": "a07bff", "chime_high": "ff8ad8"}[id], 1.3), 0, 1.68 - 0.7 * k, 0)
		"tone_door":
			b(3.4, 2.0, 0.35, alien, 0, 1.0, 0)
			for i in 5: Kit.add(_n, Kit.ring(0.2 + i * 0.17, 0.02), g("d08bff", 1.8), Vector3(0, 1.0, 0.2), Vector3(90, 0, 0))
		"wood_door":
			b(0.4, 2.0, 1.1, c("7a2f2f"), 0, 1.0, 1.1)
			b(0.4, 2.0, 1.0, c("6a4a32"), 0, 1.0, 0)
			b(0.4, 2.0, 1.0, c("6a4a32"), 0, 1.0, -1.0)
			b(0.12, 0.3, 0.05, brass, 0, 1.3, 1.67)
			b(0.3, 0.06, 0.05, brass, 0, 1.45, 1.67)
		"opera_seat":
			b(0.75, 0.35, 0.65, brass, 0, 0.18, 0)
			b(0.7, 0.18, 0.62, c("9a1f38"), 0, 0.45, 0)
			Kit.add(_n, Kit.loft([[0, 0.36, 0.1], [0.5, 0.4, 0.1], [0.8, 0.28, 0.08], [0.92, 0.1, 0.05]], 14, 3.0), c("9a1f38"), Vector3(0, 0.45, -0.28), Vector3(-8, 0, 0))
			for x in [-0.42, 0.42]: b(0.12, 0.3, 0.6, brass, x, 0.6, 0)
		"rail":
			t(0.05, 0.05, 2.2, brass, 0, 0.8, 0, Vector3(0, 0, 90))
			for i in 7: t(0.05, 0.03, 0.75, brass, -0.96 + i * 0.32, 0.4, 0)
		"rubble":
			for i in 5: b(0.3 + 0.08 * (i % 3), 0.2 + 0.06 * (i % 2), 0.3, alien if i % 2 else stone, cos(i * 1.4) * 0.35, 0.12, sin(i * 1.4) * 0.25, Vector3(i * 20, i * 47, i * 13))
		"tide":
			t(0.9, 0.8, 0.2, alien, 0, 0.1, 0)
			for i in 4: Kit.add(_n, Kit.ring(0.72, 0.04), c("8a6ac0", {"gloss": 0.9}), Vector3(0, 1.1, 0), Vector3(i * 45, i * 60, 20))
			for i in 7: o(0.34 - i * 0.03, g(["2f7fd8", "4fb0ff", "9fe8ff", "4fb0ff", "2f7fd8", "9fe8ff", "ffffff"][i], 1.4), cos(i * 1.7) * 0.24, 1.1 + sin(i * 2.3) * 0.2, sin(i * 1.7) * 0.24)
	return _n
