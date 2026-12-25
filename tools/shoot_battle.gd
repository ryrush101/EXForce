extends Node
# Plays a fight on autopilot and saves stills: -- ../tools/shoot_battle.gd encounter class every_seconds count
func _ready() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args()
	Game.fresh()
	Game.create_hero({"name": "Ryan", "class": a[2], "background": "clerk", "attrs": {"grit": 2, "aim": 2, "wits": 2, "nerve": 2, "charm": 1}, "look": {"hair_style": "short", "skin": Rig.SKINS[1], "suit": Rig.SUITS[0]}})
	Game.s.party = ["hero", "bao", "wren", "idris"]
	Game.add_xp(300)
	for u in Game.party():
		for id in Game.skill_tree(u): Game.learn(u, id)
	Game.heal_all(); Game.s.dice = "fast"
	var b := Battle.new(Content.data.encounters[a[1]])
	b.autoplay = a.size() < 6; b.model.spotlight = 90
	add_child(b)
	b.run()
	for i in int(a[4]):
		await get_tree().create_timer(float(a[3]), true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/b%02d.jpg" % i, 0.85)
	print("turns ", b.model.turn, " winner ", b.model.winner(), " fps ", Engine.get_frames_per_second())
	get_tree().quit()
