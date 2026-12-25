class_name Rig
extends Node3D
## A poseable human. Faces +Z, about 1.8 units tall. All motion is authored as poses in code.

const SKINS := ["f3cdb0", "e0ac85", "c08457", "8f5a3a", "5f3a28", "3f2720"]
const HAIRS := ["2a2028", "5a3420", "a8602c", "d9b36a", "c8c8d4", "8a3a4a", "3c6a78"]
const SUITS := ["3f6a8a", "8a4a3a", "4f7a55", "7a5a94", "b0853c", "4a5060"]
const REST := {"root": Vector3.ZERO, "hips": Vector3.ZERO, "chest": Vector3.ZERO, "head": Vector3.ZERO,
	"lsh": Vector3(4, 0, 9), "rsh": Vector3(4, 0, -9), "lel": Vector3(-14, 0, 0), "rel": Vector3(-14, 0, 0),
	"lhip": Vector3(-3, 0, 4), "rhip": Vector3(-3, 0, -4), "lkn": Vector3(5, 0, 0), "rkn": Vector3(5, 0, 0)}

## name: list of [seconds, pose changes from REST, optional event name]
const ANIMS := {
	"swing": [[0.28, {"root": Vector3(0, -0.06, -0.12), "chest": Vector3(-14, 34, 0), "rsh": Vector3(-168, 0, -18), "rel": Vector3(-52, 0, 0), "lsh": Vector3(-150, 0, -14), "lel": Vector3(-58, 0, 0), "lhip": Vector3(-26, 0, 6), "rhip": Vector3(20, 0, -8), "rkn": Vector3(22, 0, 0)}],
		[0.09, {"root": Vector3(0, -0.2, 0.3), "chest": Vector3(38, -22, 0), "head": Vector3(-18, 10, 0), "rsh": Vector3(-46, 0, -4), "rel": Vector3(-8, 0, 0), "lsh": Vector3(-50, 0, -22), "lel": Vector3(-14, 0, 0), "lhip": Vector3(-52, 0, 6), "lkn": Vector3(48, 0, 0), "rhip": Vector3(26, 0, -8), "rkn": Vector3(26, 0, 0)}, "impact"],
		[0.32, {"root": Vector3(0, -0.2, 0.3), "chest": Vector3(40, -24, 0), "head": Vector3(-18, 10, 0), "rsh": Vector3(-42, 0, -4), "rel": Vector3(-8, 0, 0), "lsh": Vector3(-46, 0, -22), "lhip": Vector3(-52, 0, 6), "lkn": Vector3(48, 0, 0), "rhip": Vector3(26, 0, -8), "rkn": Vector3(26, 0, 0)}]],
	"shoot": [[0.24, {"chest": Vector3(4, 26, 0), "head": Vector3(2, -24, 0), "rsh": Vector3(-82, -24, 4), "rel": Vector3(-8, 0, 0), "lsh": Vector3(-78, 0, -34), "lel": Vector3(-24, 0, 0), "lhip": Vector3(-20, 0, 8), "rhip": Vector3(14, 0, -10), "rkn": Vector3(12, 0, 0)}],
		[0.3, {"chest": Vector3(4, 26, 0), "head": Vector3(6, -24, 6), "rsh": Vector3(-86, -24, 4), "rel": Vector3(-4, 0, 0), "lsh": Vector3(-82, 0, -34), "lel": Vector3(-22, 0, 0), "lhip": Vector3(-20, 0, 8), "rhip": Vector3(14, 0, -10), "rkn": Vector3(12, 0, 0)}],
		[0.05, {"root": Vector3(0, 0.0, -0.08), "chest": Vector3(-8, 26, 0), "head": Vector3(-2, -24, 6), "rsh": Vector3(-100, -24, 4), "rel": Vector3(-14, 0, 0), "lsh": Vector3(-96, 0, -34), "lel": Vector3(-28, 0, 0), "lhip": Vector3(-20, 0, 8), "rhip": Vector3(18, 0, -10), "rkn": Vector3(12, 0, 0)}, "impact"],
		[0.3, {"chest": Vector3(4, 26, 0), "head": Vector3(2, -24, 0), "rsh": Vector3(-82, -24, 4), "rel": Vector3(-8, 0, 0), "lsh": Vector3(-78, 0, -34), "lel": Vector3(-24, 0, 0), "lhip": Vector3(-20, 0, 8), "rhip": Vector3(14, 0, -10)}]],
	"cast": [[0.34, {"root": Vector3(0, -0.08, 0), "chest": Vector3(12, -10, 0), "head": Vector3(12, 0, 0), "lsh": Vector3(-34, 0, -16), "lel": Vector3(-96, 0, 0), "rsh": Vector3(-34, 0, 16), "rel": Vector3(-96, 0, 0), "lkn": Vector3(18, 0, 0), "rkn": Vector3(18, 0, 0), "lhip": Vector3(-14, 0, 6), "rhip": Vector3(-14, 0, -6)}],
		[0.12, {"root": Vector3(0, 0.03, 0.1), "chest": Vector3(-8, 0, 0), "head": Vector3(-6, 0, 0), "lsh": Vector3(-96, 0, 12), "lel": Vector3(-6, 0, 0), "rsh": Vector3(-96, 0, -12), "rel": Vector3(-6, 0, 0), "lhip": Vector3(-22, 0, 6), "rhip": Vector3(16, 0, -6)}, "impact"],
		[0.36, {"root": Vector3(0, 0.03, 0.1), "chest": Vector3(-8, 0, 0), "lsh": Vector3(-92, 0, 14), "lel": Vector3(-8, 0, 0), "rsh": Vector3(-92, 0, -14), "rel": Vector3(-8, 0, 0), "lhip": Vector3(-22, 0, 6), "rhip": Vector3(16, 0, -6)}]],
	"throw": [[0.26, {"chest": Vector3(-10, 38, 0), "rsh": Vector3(-150, 0, -34), "rel": Vector3(-80, 0, 0), "lsh": Vector3(-60, 0, 10), "rhip": Vector3(16, 0, -6), "lhip": Vector3(-24, 0, 6)}],
		[0.1, {"chest": Vector3(18, -26, 0), "rsh": Vector3(-74, 0, 8), "rel": Vector3(-6, 0, 0), "lsh": Vector3(30, 0, 14), "rhip": Vector3(-20, 0, -6), "lhip": Vector3(12, 0, 6)}, "impact"], [0.25, {"chest": Vector3(14, -18, 0), "rsh": Vector3(-50, 0, 8)}]],
	"raise": [[0.3, {"root": Vector3(0, -0.1, 0), "chest": Vector3(10, 0, 0), "head": Vector3(14, 0, 0), "rsh": Vector3(-30, 0, 0), "rel": Vector3(-90, 0, 0), "lkn": Vector3(24, 0, 0), "rkn": Vector3(24, 0, 0), "lhip": Vector3(-18, 0, 6), "rhip": Vector3(-18, 0, -6)}],
		[0.16, {"root": Vector3(0, 0.05, 0), "chest": Vector3(-12, 0, 0), "head": Vector3(-18, 0, 0), "rsh": Vector3(-172, 0, -10), "rel": Vector3(-4, 0, 0), "lsh": Vector3(12, 0, 34)}, "impact"], [0.5, {"root": Vector3(0, 0.03, 0), "chest": Vector3(-12, 0, 0), "head": Vector3(-18, 0, 0), "rsh": Vector3(-170, 0, -10), "rel": Vector3(-4, 0, 0), "lsh": Vector3(12, 0, 34)}]],
	"hit": [[0.07, {"root": Vector3(0, -0.05, -0.2), "chest": Vector3(-26, 16, 6), "head": Vector3(-24, -10, 8), "lsh": Vector3(26, 0, 44), "rsh": Vector3(26, 0, -44), "lhip": Vector3(-24, 0, 6), "rhip": Vector3(14, 0, -6)}], [0.2, {"root": Vector3(0, -0.05, -0.12), "chest": Vector3(12, 8, 0), "head": Vector3(12, 0, 0)}]],
	"dodge": [[0.12, {"root": Vector3(-0.5, -0.16, -0.12), "chest": Vector3(16, 14, -18), "lhip": Vector3(-20, 0, 26), "rhip": Vector3(-20, 0, 6), "lkn": Vector3(30, 0, 0), "rkn": Vector3(44, 0, 0), "lsh": Vector3(-20, 0, 40), "rsh": Vector3(-50, 0, -30)}], [0.26, {"root": Vector3(-0.45, -0.1, -0.1), "chest": Vector3(10, 8, -10)}]],
	"guard": [[0.16, {"root": Vector3(0, -0.16, 0), "chest": Vector3(16, 22, 0), "head": Vector3(-8, -16, 0), "lsh": Vector3(-78, 0, -36), "lel": Vector3(-88, 0, 0), "rsh": Vector3(-46, 0, 8), "rel": Vector3(-104, 0, 0), "lhip": Vector3(-34, 0, 8), "lkn": Vector3(42, 0, 0), "rhip": Vector3(10, 0, -10), "rkn": Vector3(28, 0, 0)}, "impact"], [0.5, {"root": Vector3(0, -0.16, 0), "chest": Vector3(16, 22, 0), "head": Vector3(-8, -16, 0), "lsh": Vector3(-78, 0, -36), "lel": Vector3(-88, 0, 0), "rsh": Vector3(-46, 0, 8), "rel": Vector3(-104, 0, 0), "lhip": Vector3(-34, 0, 8), "lkn": Vector3(42, 0, 0), "rhip": Vector3(10, 0, -10), "rkn": Vector3(28, 0, 0)}]],
	"fall": [[0.22, {"root": Vector3(0, -0.4, -0.1), "chest": Vector3(28, 0, 0), "head": Vector3(26, 0, 0), "lhip": Vector3(-60, 0, 10), "rhip": Vector3(-20, 0, -10), "lkn": Vector3(100, 0, 0), "rkn": Vector3(100, 0, 0)}], [0.35, {"root": Vector3(0, -0.86, 0.1), "hips": Vector3(78, 14, 0), "chest": Vector3(8, 0, 10), "head": Vector3(-10, 40, 0), "lsh": Vector3(-150, 0, 30), "rsh": Vector3(-40, 0, -50), "lhip": Vector3(-10, 0, 14), "rhip": Vector3(-24, 0, -6), "rkn": Vector3(40, 0, 0)}]],
	"cheer": [[0.25, {"root": Vector3(0, 0.05, 0), "chest": Vector3(-8, 0, 0), "head": Vector3(-12, 0, 0), "rsh": Vector3(-165, 0, -18), "rel": Vector3(-30, 0, 0), "lsh": Vector3(10, 0, 24), "lel": Vector3(-90, 0, 0)}], [0.9, {"chest": Vector3(-6, 6, 0), "head": Vector3(-10, 0, 0), "rsh": Vector3(-160, 0, -14), "rel": Vector3(-44, 0, 0), "lsh": Vector3(10, 0, 24), "lel": Vector3(-90, 0, 0)}]],
}

signal event(name: String)
var joints := {}
var mats: Array[ShaderMaterial] = []
var hand: Node3D
var muzzle: Node3D
var mouth: MeshInstance3D
var brows: Array[MeshInstance3D] = []
var lids: Array[MeshInstance3D] = []
var look := {}
var pose := REST.duplicate()
var stance := {}            # held pose changes, such as a guard or a slump
var talking := false
var breathing := true
var height := 1.0
var _t := randf() * 10.0
var _tween: Tween
var _hip_y := 0.92


func _init(l := {}) -> void:
	look = l
	_build()


func m(c: Color, o := {}) -> ShaderMaterial:
	var x := Kit.mat(c, o)
	mats.append(x)
	return x


func _build() -> void:
	var skin := m(Color(look.get("skin", SKINS[1])), {"grime": 0.05, "gloss": 0.12})
	var suit_c := Color(look.get("suit", SUITS[0]))
	var suit := m(suit_c)
	var dark := m(suit_c.darkened(0.55), {"gloss": 0.15})
	var plate := m(Color(look.get("plate", "9aa3b2")), {"gloss": 0.7, "grime": 0.18})
	var trim := m(Color(look.get("trim", "e8a33d")), {"gloss": 0.4})
	var leather := m(Color("33292b"))
	var hair := m(Color(look.get("hair", HAIRS[0])), {"gloss": 0.5})
	var w: float = look.get("build", 1.0)
	height = look.get("height", 1.0)
	scale = Vector3.ONE * height
	var root := Kit.node(self)
	var hips := Kit.node(root, Vector3(0, _hip_y, 0))
	joints["root"] = root
	joints["hips"] = hips
	Kit.add(hips, Kit.loft([[-0.1, 0.1, 0.09], [-0.04, 0.165, 0.125], [0.06, 0.165, 0.12], [0.12, 0.14, 0.105]], 14, 2.6), dark, Vector3.ZERO, Vector3.ZERO, Vector3(w, 1, w))
	Kit.add(hips, Kit.loft([[-0.03, 0.17, 0.13], [-0.02, 0.18, 0.14], [0.02, 0.18, 0.14], [0.03, 0.17, 0.13]], 14, 2.6), leather, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(w, 1, w))
	Kit.add(hips, Kit.box(0.07, 0.06, 0.03), trim, Vector3(0, 0.07, 0.14 * w))
	for x in [-0.15, 0.13]:
		Kit.add(hips, Kit.box(0.09, 0.1, 0.06), leather, Vector3(x * w, 0.02, 0.1 * w), Vector3(0, x * 120, 0))
	var chest := Kit.node(hips, Vector3(0, 0.13, 0))
	joints["chest"] = chest
	Kit.add(chest, Kit.loft([[-0.04, 0.13, 0.1], [0.04, 0.142, 0.108], [0.18, 0.185, 0.132], [0.31, 0.205, 0.13], [0.39, 0.15, 0.1], [0.42, 0.07, 0.065]], 16, 2.5), suit, Vector3.ZERO, Vector3.ZERO, Vector3(w, 1, w))
	if look.get("armor", true):
		Kit.add(chest, Kit.loft([[0.1, 0.13, 0.05], [0.14, 0.178, 0.07], [0.3, 0.19, 0.075], [0.35, 0.14, 0.05]], 14, 3.6), plate, Vector3(0, 0, 0.085 * w), Vector3(-4, 0, 0), Vector3(w, 1, w))
		Kit.add(chest, Kit.box(0.09, 0.025, 0.02), trim, Vector3(0.08 * w, 0.27, 0.163 * w))
	else:
		Kit.add(chest, Kit.box(0.025, 0.32, 0.015), trim, Vector3(0, 0.2, 0.13 * w), Vector3(-3, 0, 0))
		Kit.add(chest, Kit.box(0.12, 0.05, 0.03), dark, Vector3(0.09 * w, 0.27, 0.125 * w), Vector3(-6, 14, 0))
		Kit.add(chest, Kit.box(0.12, 0.05, 0.03), dark, Vector3(-0.09 * w, 0.27, 0.125 * w), Vector3(-6, -14, 0))
	if look.get("coat", false):
		var coat := m(Color(look.get("coat_color", "d8d4c8")))
		Kit.add(chest, Kit.loft([[-0.5, 0.25, 0.2], [-0.2, 0.2, 0.165], [0.1, 0.175, 0.14], [0.34, 0.21, 0.138], [0.41, 0.12, 0.09]], 16, 2.4), coat, Vector3(0, 0, -0.022), Vector3.ZERO, Vector3(w, 1, w))
		Kit.add(chest, Kit.box(0.12, 0.62, 0.03), suit, Vector3(0, -0.04, 0.145 * w))
	if look.get("pack", true):
		Kit.add(chest, Kit.box(0.26, 0.3, 0.13), leather, Vector3(0, 0.2, -0.19 * w))
		Kit.add(chest, Kit.tube(0.035, 0.035, 0.26), plate, Vector3(0.09, 0.2, -0.27 * w))
		Kit.add(chest, Kit.box(0.05, 0.05, 0.03), Kit.glow(Color(look.get("lamp", "7fe0ff")), 2.0), Vector3(-0.07, 0.28, -0.26 * w))
	Kit.add(chest, Kit.loft([[0, 0.1, 0.09], [0.02, 0.115, 0.105], [0.07, 0.1, 0.095], [0.08, 0.085, 0.08]], 14), dark, Vector3(0, 0.38, 0))
	Kit.add(chest, Kit.tube(0.055, 0.055, 0.14), skin, Vector3(0, 0.46, 0))
	_head(Kit.node(chest, Vector3(0, 0.5, 0.01)), skin, hair, plate, trim)
	for s in [["l", 1.0], ["r", -1.0]]:
		var side: float = s[1]
		var sh := Kit.node(chest, Vector3(0.225 * w * side, 0.33, 0))
		joints[s[0] + "sh"] = sh
		Kit.add(sh, Kit.limb(0.072 * w, 0.056 * w, 0.25), suit)
		if look.get("armor", true):
			Kit.add(sh, Kit.loft([[-0.09, 0.1, 0.1], [-0.05, 0.108, 0.108], [0.03, 0.09, 0.09], [0.075, 0.03, 0.03]], 14, 2.6), plate, Vector3(0.018 * side, 0.015, 0), Vector3(0, 0, 14 * side), Vector3(w, 1, w))
			Kit.add(sh, Kit.loft([[-0.1, 0.1, 0.1], [-0.095, 0.112, 0.112], [-0.075, 0.112, 0.112], [-0.07, 0.1, 0.1]], 14, 2.6), trim, Vector3(0.018 * side, 0.015, 0), Vector3(0, 0, 14 * side), Vector3(w, 1, w))
		else:
			Kit.add(sh, Kit.tube(0.066 * w, 0.066 * w, 0.03), trim, Vector3(0, -0.13, 0))
		var el := Kit.node(sh, Vector3(0, -0.25, 0))
		joints[s[0] + "el"] = el
		Kit.add(el, Kit.limb(0.056 * w, 0.045 * w, 0.2), suit)
		Kit.add(el, Kit.tube(0.052 * w, 0.066 * w, 0.12), leather, Vector3(0, -0.15, 0))
		var h := Kit.node(el, Vector3(0, -0.25, 0))
		Kit.add(h, Kit.ball(0.05, 0.058, 0.055), leather, Vector3(0, -0.02, 0.005))
		Kit.add(h, Kit.ball(0.018, 0.035, 0.02), leather, Vector3(-0.04 * side, -0.015, 0.035), Vector3(-30, 0, 0))
		if side < 0:
			hand = h
		else:
			joints["lhand"] = h
		var hp := Kit.node(hips, Vector3(0.088 * w * side, -0.04, 0))
		joints[s[0] + "hip"] = hp
		Kit.add(hp, Kit.limb(0.09 * w, 0.066 * w, 0.38), dark)
		var kn := Kit.node(hp, Vector3(0, -0.4, 0))
		joints[s[0] + "kn"] = kn
		Kit.add(kn, Kit.limb(0.064 * w, 0.052 * w, 0.32), dark)
		if look.get("armor", true):
			Kit.add(kn, Kit.box(0.1, 0.11, 0.05), plate, Vector3(0, 0, 0.06), Vector3.ZERO, Vector3(w, 1, 1))
		Kit.add(kn, Kit.loft([[-0.38, 0.065, 0.075], [-0.34, 0.078, 0.09], [-0.18, 0.075, 0.08], [-0.13, 0.082, 0.088], [-0.11, 0.07, 0.076]], 14), leather)
		Kit.add(kn, Kit.loft([[-0.05, 0.062, 0.12], [-0.04, 0.07, 0.13], [0.0, 0.066, 0.12], [0.05, 0.05, 0.07, 0, -0.04]], 14, 2.6), leather, Vector3(0, -0.42, 0.045))
		Kit.add(kn, Kit.box(0.14, 0.025, 0.26), dark, Vector3(0, -0.465, 0.045))
	_weapon(look.get("weapon", ""))
	apply(REST)


func _head(head: Node3D, skin: Material, hair: Material, plate: Material, trim: Material) -> void:
	joints["head"] = head
	Kit.add(head, Kit.loft([[-0.01, 0.05, 0.05, 0, 0.03], [0.015, 0.085, 0.085, 0, 0.03], [0.07, 0.118, 0.122, 0, 0.012], [0.15, 0.14, 0.15], [0.23, 0.142, 0.156], [0.3, 0.115, 0.13], [0.34, 0.05, 0.06]], 18, 2.2), skin)
	Kit.add(head, Kit.loft([[-0.03, 0.02, 0.022], [-0.015, 0.024, 0.03], [0.03, 0.012, 0.012]], 8), skin, Vector3(0, 0.125, 0.152), Vector3(-10, 0, 0))
	for s in [1.0, -1.0]:
		Kit.add(head, Kit.ball(0.02, 0.038, 0.03, 10), skin, Vector3(0.14 * s, 0.14, -0.005))
		var eye := Kit.add(head, Kit.ball(0.03, 0.031, 0.014, 12), Kit.mat(Color("f4f1ea"), {"outline": false, "grime": 0.0}), Vector3(0.053 * s, 0.165, 0.136), Vector3(0, 14 * s, 0))
		Kit.add(eye, Kit.ball(0.017, 0.02, 0.008, 12), Kit.mat(Color(look.get("eyes", "3a5a6a")), {"outline": false}), Vector3(-0.002 * s, 0, 0.011))
		Kit.add(eye, Kit.ball(0.009, 0.011, 0.005, 10), Kit.mat(Color("0d0b12"), {"outline": false, "rim": 0.0}), Vector3(-0.002 * s, 0, 0.018))
		Kit.add(eye, Kit.ball(0.005), Kit.glow(Color.WHITE, 1.0), Vector3(0.007, 0.009, 0.021))
		lids.append(Kit.add(head, Kit.ball(0.034, 0.034, 0.018, 12), Kit.mat(Color(look.get("skin", SKINS[1])).darkened(0.1), {"outline": false}), Vector3(0.053 * s, 0.165, 0.137), Vector3(0, 14 * s, 0)))
		lids[-1].visible = false
		brows.append(Kit.add(head, Kit.box(0.06, 0.013, 0.016), Kit.mat(Color(look.get("hair", HAIRS[0])).darkened(0.15), {"outline": false}), Vector3(0.056 * s, 0.213, 0.147), Vector3(0, 16 * s, -6 * s)))
	mouth = Kit.add(head, Kit.ball(0.034, 0.008, 0.01, 12), Kit.mat(Color(look.get("skin", SKINS[1])).darkened(0.55).lerp(Color("7a2030"), 0.4), {"outline": false}), Vector3(0, 0.065, 0.131))
	var style: String = look.get("hair_style", "short")
	match style:
		"short":
			Kit.add(head, Kit.loft([[0.16, 0.12, 0.1, 0, -0.055], [0.2, 0.151, 0.14, 0, -0.03], [0.27, 0.15, 0.155, 0, -0.005], [0.33, 0.12, 0.135], [0.375, 0.05, 0.06, 0.01, 0.0]], 16, 2.3), hair)
			Kit.add(head, Kit.ball(0.1, 0.04, 0.05), hair, Vector3(0.03, 0.3, 0.12), Vector3(20, 0, -14))
		"bob":
			Kit.add(head, Kit.loft([[0.0, 0.145, 0.09, 0, -0.07], [0.04, 0.165, 0.11, 0, -0.065], [0.2, 0.165, 0.145, 0, -0.035], [0.29, 0.148, 0.158], [0.35, 0.1, 0.11], [0.375, 0.03, 0.03]], 16, 2.3), hair)
			Kit.add(head, Kit.ball(0.12, 0.05, 0.05), hair, Vector3(-0.02, 0.285, 0.115), Vector3(16, 0, 8))
			for s in [1.0, -1.0]:
				Kit.add(head, Kit.ball(0.035, 0.12, 0.06), hair, Vector3(0.142 * s, 0.13, 0.045))
		"bun":
			Kit.add(head, Kit.loft([[0.14, 0.12, 0.1, 0, -0.055], [0.2, 0.15, 0.14, 0, -0.03], [0.28, 0.148, 0.158], [0.345, 0.1, 0.12], [0.37, 0.03, 0.04]], 16, 2.3), hair)
			Kit.add(head, Kit.ball(0.075), hair, Vector3(0, 0.36, -0.1))
			Kit.add(head, Kit.ring(0.045, 0.014), trim, Vector3(0, 0.32, -0.075), Vector3(-40, 0, 0))
		"locs":
			Kit.add(head, Kit.loft([[0.12, 0.13, 0.1, 0, -0.055], [0.2, 0.155, 0.145, 0, -0.03], [0.29, 0.15, 0.158], [0.35, 0.1, 0.12], [0.375, 0.03, 0.04]], 16, 2.3), hair)
			for i in 11:
				var a := deg_to_rad(-20.0 + i * 22.0)
				Kit.add(head, Kit.limb(0.026, 0.02, 0.17 + 0.03 * (i % 3)), hair, Vector3(cos(a) * 0.145, 0.17, -sin(a) * 0.13 - 0.01), Vector3(0, 0, cos(a) * 9))
		"buzz":
			Kit.add(head, Kit.loft([[0.16, 0.13, 0.1, 0, -0.05], [0.22, 0.147, 0.147, 0, -0.014], [0.3, 0.121, 0.137], [0.348, 0.05, 0.06]], 16, 2.2), hair)
		"wild":
			Kit.add(head, Kit.loft([[0.12, 0.13, 0.1, 0, -0.055], [0.2, 0.155, 0.145, 0, -0.03], [0.29, 0.15, 0.158], [0.35, 0.1, 0.12], [0.375, 0.03, 0.04]], 16, 2.3), hair)
			for i in 13:
				var a := TAU * i / 13.0
				Kit.add(head, Kit.loft([[-0.02, 0.05, 0.05], [0.05, 0.035, 0.035], [0.13, 0.006, 0.006]], 8), hair, Vector3(cos(a) * 0.1, 0.27 + 0.03 * (i % 2), sin(a) * 0.09 - 0.03), Vector3(sin(a) * 55, 0, -cos(a) * 60))
	if look.get("glasses", false):
		for s in [1.0, -1.0]:
			Kit.add(head, Kit.ring(0.042, 0.006), trim, Vector3(0.056 * s, 0.163, 0.158), Vector3(90, 0, -12 * s))
		Kit.add(head, Kit.box(0.03, 0.008, 0.008), trim, Vector3(0, 0.168, 0.165))
	if look.get("goggles", false):
		Kit.add(head, Kit.loft([[0, 0.15, 0.16], [0.005, 0.158, 0.168], [0.035, 0.158, 0.168], [0.04, 0.15, 0.16]], 16, 2.2), Kit.mat(Color("33292b")), Vector3(0, 0.245, 0))
		for s in [1.0, -1.0]:
			Kit.add(head, Kit.tube(0.042, 0.036, 0.04), trim, Vector3(0.055 * s, 0.265, 0.155), Vector3(80, 0, -10 * s))
			Kit.add(head, Kit.tube(0.03, 0.03, 0.045), Kit.glow(Color("8ff0d0"), 1.2), Vector3(0.055 * s, 0.266, 0.158), Vector3(80, 0, -10 * s))
	if look.get("beard", false):
		Kit.add(head, Kit.loft([[-0.05, 0.05, 0.04, 0, 0.09], [-0.02, 0.095, 0.075, 0, 0.065], [0.04, 0.128, 0.115, 0, 0.022], [0.09, 0.136, 0.09, 0, 0.0], [0.13, 0.142, 0.03, 0, 0.0]], 16, 2.2), hair)
		Kit.add(head, Kit.ball(0.055, 0.016, 0.016), hair, Vector3(0, 0.09, 0.142))
		mouth.position = Vector3(0, 0.062, 0.142)
	if look.get("cap", false):
		var cap := m(Color(look.get("cap_color", "26364a")))
		Kit.add(head, Kit.loft([[0.23, 0.155, 0.166], [0.27, 0.158, 0.17], [0.3, 0.18, 0.19], [0.36, 0.17, 0.18], [0.38, 0.1, 0.1]], 16, 2.2), cap)
		Kit.add(head, Kit.box(0.24, 0.018, 0.13), Kit.mat(Color("14141c"), {"gloss": 0.9}), Vector3(0, 0.243, 0.19), Vector3(12, 0, 0))
		Kit.add(head, Kit.ball(0.026, 0.03, 0.012), trim, Vector3(0, 0.315, 0.186))


func _weapon(id: String) -> void:
	muzzle = Kit.node(hand, Vector3(0, -0.2, 0.05))
	var steel := m(Color("8d97a5"), {"gloss": 0.9, "grime": 0.2})
	var dark := m(Color("2c2f3a"), {"gloss": 0.5})
	var brass := m(Color("d79a3c"), {"gloss": 0.9})
	match id:
		"hammer":
			var g := Kit.node(hand, Vector3(0, -0.02, 0.0), Vector3(90, 0, 0))
			Kit.add(g, Kit.tube(0.022, 0.022, 0.95), dark, Vector3(0, 0.22, 0))
			Kit.add(g, Kit.box(0.2, 0.2, 0.36), steel, Vector3(0, 0.7, 0))
			Kit.add(g, Kit.box(0.23, 0.08, 0.1), brass, Vector3(0, 0.7, 0))
			Kit.add(g, Kit.box(0.15, 0.15, 0.02), Kit.glow(Color("ffb050"), 2.5), Vector3(0, 0.7, 0.185))
			muzzle.position = Vector3(0, -0.15, 0.7)
		"maul":
			var g := Kit.node(hand, Vector3(0, -0.02, 0.0), Vector3(90, 0, 0))
			Kit.add(g, Kit.tube(0.024, 0.024, 0.8), dark, Vector3(0, 0.18, 0))
			Kit.add(g, Kit.ball(0.12, 0.16, 0.12), steel, Vector3(0, 0.6, 0))
			for i in 3:
				Kit.add(g, Kit.ring(0.115, 0.018), Kit.glow(Color("8fd8ff"), 2.0), Vector3(0, 0.52 + i * 0.08, 0))
			muzzle.position = Vector3(0, -0.1, 0.6)
		"rifle":
			var g := Kit.node(hand, Vector3(0, -0.02, 0.03))
			Kit.add(g, Kit.box(0.06, 0.4, 0.1), dark, Vector3(0, -0.12, 0.04))
			Kit.add(g, Kit.box(0.05, 0.22, 0.12), brass, Vector3(0, 0.17, 0.0), Vector3(-10, 0, 0))
			Kit.add(g, Kit.tube(0.02, 0.016, 0.6), steel, Vector3(0, -0.58, 0.06))
			Kit.add(g, Kit.tube(0.03, 0.03, 0.09), dark, Vector3(0, -0.86, 0.06))
			Kit.add(g, Kit.tube(0.028, 0.034, 0.2), steel, Vector3(0, -0.1, 0.13))
			Kit.add(g, Kit.tube(0.024, 0.024, 0.02), Kit.glow(Color("ff7a5a"), 2.0), Vector3(0, -0.21, 0.13))
			muzzle.position = Vector3(0, -0.95, 0.09)
		"arc":
			var g := Kit.node(hand, Vector3(0, -0.02, 0.03))
			Kit.add(g, Kit.box(0.09, 0.26, 0.12), dark, Vector3(0, -0.1, 0.02))
			for i in 3:
				Kit.add(g, Kit.ring(0.055, 0.014), brass, Vector3(0, -0.26 - i * 0.06, 0.02))
			Kit.add(g, Kit.tube(0.02, 0.02, 0.24), steel, Vector3(0, -0.32, 0.02))
			Kit.add(g, Kit.ball(0.038), Kit.glow(Color("9fe8ff"), 3.0), Vector3(0, -0.47, 0.02))
			muzzle.position = Vector3(0, -0.5, 0.05)
		"beaker":
			var g := Kit.node(hand, Vector3(0, -0.03, 0.05))
			Kit.add(g, Kit.tube(0.05, 0.05, 0.3), dark, Vector3(0, -0.08, 0.02))
			Kit.add(g, Kit.tube(0.03, 0.055, 0.14), brass, Vector3(0, -0.29, 0.02), Vector3(180, 0, 0))
			for s in [1.0, -1.0]:
				Kit.add(g, Kit.tube(0.028, 0.028, 0.15), Kit.glow(Color("b0ff6a") if s > 0 else Color("ff8a4a"), 1.8), Vector3(0.06 * s, -0.06, 0.06))
			muzzle.position = Vector3(0, -0.38, 0.05)
		"kit":
			var g := Kit.node(hand, Vector3(0, -0.03, 0.04))
			Kit.add(g, Kit.box(0.07, 0.22, 0.09), m(Color("e8ecef")), Vector3(0, -0.07, 0.02))
			Kit.add(g, Kit.tube(0.012, 0.012, 0.2), steel, Vector3(0, -0.26, 0.02))
			Kit.add(g, Kit.box(0.075, 0.03, 0.095), Kit.glow(Color("ff6a7a"), 1.4), Vector3(0, -0.02, 0.02))
			muzzle.position = Vector3(0, -0.36, 0.05)
		"clipboard":
			Kit.add(joints["lhand"], Kit.box(0.2, 0.28, 0.015), m(Color("8a5a34")), Vector3(-0.05, -0.02, 0.08), Vector3(60, 0, 0))
			Kit.add(joints["lhand"], Kit.box(0.17, 0.24, 0.012), m(Color("f2ecd8")), Vector3(-0.05, -0.01, 0.092), Vector3(60, 0, 0))


func apply(p: Dictionary) -> void:
	for k in REST:
		var v: Vector3 = p.get(k, REST[k])
		if k == "root":
			joints.root.position = v
		else:
			joints[k].rotation_degrees = v


func _process(delta: float) -> void:
	if not breathing:
		return
	_t += delta
	var b := sin(_t * 1.9)
	var p := pose.duplicate()
	p.chest += Vector3(b * 1.3, sin(_t * 0.7) * 1.2, 0)
	p.head += Vector3(-b * 0.9, sin(_t * 0.53) * 3.0, 0)
	p.lsh += Vector3(0, 0, b * 1.6)
	p.rsh += Vector3(0, 0, -b * 1.6)
	p.root += Vector3(0, b * 0.004, 0)
	if talking:
		var q := absf(sin(_t * 11.0) * sin(_t * 4.3))
		mouth.scale = Vector3(1.0 - q * 0.25, 1.0 + q * 2.6, 1.0)
		p.head += Vector3(sin(_t * 5.0) * 2.2, sin(_t * 2.1) * 4.0, sin(_t * 3.3) * 1.5)
	else:
		mouth.scale = Vector3.ONE
	apply(p)
	var blink := fmod(_t, 3.7) < 0.11
	for l in lids:
		l.visible = blink


func _blend(k: float, from: Dictionary, to: Dictionary) -> void:
	for j in REST:
		pose[j] = (from[j] as Vector3).lerp(to[j], k)


func target_pose(changes: Dictionary) -> Dictionary:
	var p := REST.duplicate()
	p.merge(stance, true)
	p.merge(changes, true)
	return p


## Plays an animation and returns when it is finished. Emits event("impact") at the moment of contact.
func play(anim: String, hold := false) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var last := pose.duplicate()
	for step in ANIMS[anim]:
		var to := target_pose(step[1])
		_tween.tween_method(_blend.bind(last, to), 0.0, 1.0, step[0]).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if step[0] > 0.13 else Tween.EASE_IN)
		if step.size() > 2:
			_tween.tween_callback(event.emit.bind(step[2]))
		last = to
	if not hold:
		_tween.tween_method(_blend.bind(last, target_pose({})), 0.0, 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	await _tween.finished


func set_stance(s: Dictionary) -> void:
	stance = s
	pose = target_pose({})


func walk_pose(phase: float, run := 1.0) -> void:
	var s := sin(phase * TAU)
	var c := cos(phase * TAU)
	var p := REST.duplicate()
	p.root = Vector3(0, absf(c) * 0.035 - 0.02, 0)
	p.hips = Vector3(5, s * 7, 0)
	p.chest = Vector3(4, -s * 14, 0)
	p.head = Vector3(-4, s * 6, 0)
	p.lhip = Vector3(-s * 34 * run - 6, 0, 2)
	p.rhip = Vector3(s * 34 * run - 6, 0, -2)
	p.lkn = Vector3(clampf(14 + c * 42, 4, 60) if c > -0.2 else 6.0, 0, 0)
	p.rkn = Vector3(clampf(14 - c * 42, 4, 60) if c < 0.2 else 6.0, 0, 0)
	p.lsh = Vector3(s * 32, 0, 8)
	p.rsh = Vector3(-s * 32, 0, -8)
	p.lel = Vector3(-26 + minf(s, 0) * 18, 0, 0)
	p.rel = Vector3(-26 - maxf(s, 0) * 18, 0, 0)
	pose = p
	apply(p)


func flash(amount := 1.0) -> void:
	var t := create_tween()
	t.tween_method(func(v): for x in mats: x.set_shader_parameter("flash", v), amount, 0.0, 0.22)


func muzzle_position() -> Vector3:
	return muzzle.global_position


func center() -> Vector3:
	return joints.chest.global_position + Vector3(0, 0.15, 0) if is_inside_tree() else Vector3(0, 1.1, 0)
