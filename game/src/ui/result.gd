class_name ResultScreen
extends Control
## After a fight: Ottoline's review, then experience, credits and loot.

signal done
const LINES := {
	5: ["I laughed. I wept. I dimmed the lights for you.", "They'll be talking about this one, and I'll be the one talking.", "Five. Don't let it go to your head. It's gone to mine."],
	4: ["A confident performance. I only winced once.", "Good bones, good pace, very loud. I approve.", "Sharp. I'd have cut the part where people were bleeding."],
	3: ["Serviceable. Like the chairs.", "The middle dragged, but nobody left.", "You hit your marks. Some of your marks hit you."],
	2: ["I have seen better fights over a coat check.", "The enemy got the bigger laugh.", "We'll fix it in rehearsal."],
	1: ["Everyone lived. That's the review.", "I am told the critics were kind. I am the critic. I wasn't.", "Let us never speak of the second act."]}
var _wait_ok := false


func _init(main: Main, id: String, model: BattleModel, rehearsal: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var enc: Dictionary = Content.data.encounters[id]
	var r := model.review()
	var xp: int = 0
	for u in model.units:
		if u.side == 1: xp += int(Content.enemy(u.id).get("xp", 0))
	var credits: int = int(enc.credits) + int(r.stars) * 4
	var loot := []
	if rehearsal:
		xp = 0
		credits = r.stars * 5
	else:
		for i in enc.loot:
			loot.append(i)
			Game.give(i, 1, true)
		if not Game.flag("reviewed_" + id):
			Game.s.stars.append(r.stars)
			Game.set_flag("reviewed_" + id)
	Game.s.credits += credits
	var ups := Game.add_xp(xp)
	if Game.s.rooms.has("infirmary"): Game.heal_all()
	var dim := ColorRect.new()
	dim.color = Color("060812a8")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := UI.vbox(12)
	var p := UI.panel(v, Color("10152af8"), UI.GOLD)
	p.custom_minimum_size = Vector2(760, 0)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	add_child(c)
	v.add_child(UI.title("Tonight's review", 34))
	var stars := UI.hbox(6)
	v.add_child(stars)
	v.add_child(UI.rich("[color=#ffd98a]“%s”[/color]  Ottoline" % LINES[r.stars].pick_random(), 20, 730))
	var t: Dictionary = r.tally
	v.add_child(UI.rich("[color=#95a2c0]Cues hit[/color] %d    [color=#95a2c0]Shields broken[/color] %d    [color=#95a2c0]Criticals[/color] %d    [color=#95a2c0]Showstoppers[/color] %d    [color=#95a2c0]Turns[/color] %d    [color=#95a2c0]Knocked down[/color] %d" % [t.cues, t.breaks, t.crits, t.shows, t.turns, t.downs], 16, 730))
	var gains := "[b]+%d XP[/b]    [b]+%d credits[/b]" % [xp, credits]
	for i in loot: gains += "    [color=#%s]%s[/color]" % [Game.rarity_color(i).to_html(false), Content.item(i).name]
	v.add_child(UI.rich(gains, 19, 730))
	if Game.s.rooms.has("infirmary"): v.add_child(UI.label("The infirmary patched everyone up.", 17, UI.GOOD))
	if not ups.is_empty():
		var names := ups.map(func(x): return str(Game.s.units[x].name).get_slice(" ", 0))
		v.add_child(UI.label("LEVEL %d" % Game.hero().level, 34, UI.GOOD, UI.MARQUEE))
		v.add_child(UI.label("%s: +6 health, +1 to hit, and a skill to choose (press Tab)." % ", ".join(names), 17))
	var b := UI.button("Continue", func(): done.emit())
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 170
	v.add_child(b)
	p.modulate.a = 0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_callback(func(): b.grab_focus())
	for i in 5:
		var s := StarBadge.new(i < r.stars)
		stars.add_child(s)
		if i < r.stars:
			tw.tween_callback(func(): s.pop(); Sfx.play("stamp", 0.9 + i * 0.08, 0.7))
			tw.tween_interval(0.2)
	tw.tween_callback(func(): Sfx.play("applause" if r.stars > 3 else "blip", 1, 0.6); if not ups.is_empty(): Sfx.play("level"))


class StarBadge extends Control:
	var lit := false
	var will: bool
	func _init(w: bool) -> void:
		will = w
		custom_minimum_size = Vector2(54, 54)
		pivot_offset = Vector2(27, 27)
	func pop() -> void:
		lit = true
		queue_redraw()
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + i * PI / 5
			pts.append(Vector2(27, 28) + Vector2(cos(a), sin(a)) * (25.0 if i % 2 == 0 else 11.0))
		draw_colored_polygon(pts, UI.GOLD if lit else Color("232c48"))
		pts.append(pts[0])
		draw_polyline(pts, Color("fff0c0") if lit else Color("3f4f78"), 2, true)
