class_name DiceTray
extends PanelContainer
## Shows a check from start to finish: the die, each bonus as it is added, the target and the verdict.

var die := DieView.new(140)
var heading := UI.label("", 19, UI.GOLD, UI.BOLD)
var sums := UI.rich("", 19, 470)
var verdict := UI.label("", 32, UI.TEXT, UI.MARQUEE)


func _init() -> void:
	add_theme_stylebox_override("panel", UI.box(Color("0d1122f5"), UI.GOLD, 2, 8, 12))
	var h := UI.hbox(16)
	add_child(h)
	h.add_child(die)
	var v := UI.vbox(6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(heading)
	v.add_child(sums)
	v.add_child(verdict)
	sums.custom_minimum_size.y = 56
	visible = false


static func speed() -> float:
	return {"full": 1.0, "fast": 0.45, "instant": 0.0}[Game.s.get("dice", "full")]


func show_check(title: String, r: Dictionary, verdicts := ["SUCCESS", "FAILURE"]) -> void:
	var k := speed()
	visible = true
	heading.text = title
	sums.text = "[color=#95a2c0]Target number %d[/color]" % r.target
	verdict.text = " "
	await die.roll(r.die, 0.85 * k)
	var text := "[b]%d[/b] [color=#95a2c0]on the die[/color]" % r.die
	sums.text = text
	for m in r.mods:
		await _wait(0.16 * k)
		text += "  %s [color=#95a2c0]%s[/color]" % [UI.signed(int(m[1])), m[0]]
		sums.text = text
		if k > 0: Sfx.play("blip", 1.0 + 0.06 * r.mods.find(m))
	await _wait(0.2 * k)
	sums.text = text + "\n= [b]%d[/b] [color=#95a2c0]against %d[/color]" % [r.total, r.target]
	verdict.text = ("A 20! " if r.crit else ("A 1. " if r.fumble else "")) + (verdicts[0] if r.success else verdicts[1])
	verdict.add_theme_color_override("font_color", UI.GOLD if r.crit else (UI.GOOD if r.success else UI.BAD))
	Sfx.play("crit" if r.crit else ("fumble" if r.fumble else ("cue" if r.success else "cancel")))
	await _wait(maxf(0.95 * k, 0.45))


func _wait(s: float) -> void:
	if s > 0.0:
		await get_tree().create_timer(s).timeout
