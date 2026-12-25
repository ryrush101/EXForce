extends Node
# Opens the real game at a chosen moment and saves stills: -- ../tools/shots.gd scene
var main: Main
var n := 0
func _ready() -> void: _go.call_deferred()
func snap(wait := 0.6) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/s_%s_%02d.jpg" % [OS.get_cmdline_user_args()[1], n], 0.88)
	n += 1
func hero(cls := "breacher") -> void:
	Game.fresh()
	Game.create_hero({"name": "Remy Oduya", "class": cls, "background": "clerk", "attrs": {"grit": 2, "aim": 2, "wits": 2, "nerve": 2, "charm": 1}, "look": {"hair_style": "short", "skin": Rig.SKINS[2], "suit": Rig.SUITS[0], "hair": Rig.HAIRS[0]}})
	await main._dress_hero()
func key(k: int, wait := 0.25) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(wait).timeout
func team(l: int) -> void:
	all(); Game.add_xp(Rules.XP_LEVELS[l])
	for u in Game.party(): for id in Game.skill_tree(u): Game.learn(u, id)
	Game.heal_all()
func all() -> void: Game.s.party = ["hero", "bao", "wren", "idris"]
func _go() -> void:
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	var what: String = OS.get_cmdline_user_args()[1]
	await get_tree().create_timer(0.5).timeout
	match what:
		"title":
			await snap(1.5)
		"create":
			main.new_game()
			await snap(1.5)
			for i in 3:
				main.screen._next()
				await snap(0.6 if i < 2 else 3.2)
		"ship":
			await hero()
			main.clear_stage()
			main.go_world("understudy", "start")
			await snap(1.6)
			await snap(1.5)
			main.dialogue.visible = false
			Game.set_flag("captain_gone")
			for p in [[10, 14], [27, 15], [18, 23], [12, 23], [18, 30]]:
				main.world.hero.position = Vector2(p[0], p[1]) * 32
				main.world._follow(1.0)
				await snap(0.4)
		"moor":
			await hero()
			all()
			for f in ["captain_gone", "seen_moor", "seen_vault"]: Game.set_flag(f)
			await main.go_world("lull_moor", "start")
			main.world.grace = 100
			for p in [[23, 34], [15, 24], [31, 17], [23, 7]]:
				main.world.hero.position = Vector2(p[0], p[1]) * 32
				main.world._follow(1.0)
				await snap(0.5)
			await main.go_world("lull_vault", "start")
			main.world.grace = 100
			for p in [[19, 27], [19, 16], [33.5, 14.5], [19, 6]]:
				main.world.hero.position = Vector2(p[0], p[1]) * 32
				main.world._follow(1.0)
				await snap(0.5)
		"space":
			await hero()
			for q in ["survey", "room"]: Game.quest(q, 1)
			Game.quest("survey", 2)
			await main.go_space()
			main.space.auto_dir = Vector2(0.4, -1)
			await snap(1.0)
			main.space.auto_dir = Vector2.ZERO
			main.space._enter("scald")
			Game.s.planets.scald.sites = ["mine_ferrite", "mine_ember"]; main.space.orbit._menu()
			await snap(0.6)
			main.space.orbit._scan("mineral")
			await snap(0.4)
			main.space.orbit.scan.value = main.space.orbit.scan.target
			main.space.orbit.scan.lock()
			await snap(2.0)
			await snap(1.5)
			main.space.orbit._mine("mine_ember")
			await snap(0.4)
			main.space.orbit.dig._dig(true)
			await snap(3.6)
			main.space.leave_orbit()
			for p in ["regret", "lull"]:
				main.space._enter(p)
				await snap(0.5)
				main.space.leave_orbit()
		"menus":
			await hero()
			all(); Game.add_xp(130)
			for i in ["opera_glasses", "lucky_stamp", "loud_boots", "bark_plate", "jolt"]: Game.give(i, 1, true)
			for m in [["ferrite", 9], ["emberglass", 3], ["resonite", 1]]: Game.give(m[0], m[1], true)
			for l in ["scald", "lull", "vault"]: Game.log_entry(l)
			for f in ["captain_gone", "studied"]: Game.set_flag(f)
			Game.quest("survey", 4); Game.quest("room", 2)
			await main.go_world("understudy", "bay")
			for t in ["party", "bag", "quests", "log", "system"]:
				main.open(PauseMenu.new(main, t))
				await snap(0.6)
			main.open(BuildScreen.new(main))
			await snap(0.6)
			main.open(EndingScreen.new(main))
			await snap(5.0)
			main.close()
			main.auto_battle = true
			var m := BattleModel.new()
			m.setup(Game.party(), ["drone"]); m.tally.cues = 2; m.tally.shows = 1; m.tally.breaks = 2; m.tally.types = {"arc": 1, "heat": 1, "sonic": 1}
			var r := ResultScreen.new(main, "vault_guard", m, false)
			main.root.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await snap(2.4)
			r.queue_free()
			var d := DefeatScreen.new(); main.root.add_child(d); d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await snap(0.6)
		"fight":
			await hero("fixer"); team(2); Game.set_flag("seen_moor")
			await main.go_world("lull_moor", "start")
			while main.dialogue.active: await key(KEY_SPACE, 0.05)
			main.fight("moor_bailiff", true)
			await snap(0.55)
			while main.battle == null: await get_tree().process_frame
			main.battle.model.units[0].time = -50.0
			while main.battle._picker.is_empty(): await get_tree().create_timer(0.1).timeout
			await snap(0.7)
			await key(KEY_DOWN); await key(KEY_DOWN)
			await snap(0.3)
			await key(KEY_UP); await key(KEY_UP); await key(KEY_ENTER)
			await snap(0.5)
			await key(KEY_RIGHT); await snap(0.4)
			await key(KEY_ESCAPE); await snap(0.4)
			await key(KEY_ENTER); await key(KEY_ENTER)
			for i in 5: await snap(0.7)
		"boss":
			await hero(); team(3)
			var b := Battle.new(Content.data.encounters.boss)
			b.autoplay = true; b.model.spotlight = 95; Game.s.dice = "fast"
			main.clear_stage(); main.curtain.color.a = 0.0; main.hud.visible = false
			main.add_child(b); b.run()
			for i in 12: await snap(2.2)
		"save":
			await hero()
			for f in ["captain_gone", "bao_loaf"]: Game.set_flag(f)
			Game.quest("survey", 2); Game.give("ferrite", 5)
			await main.go_world("understudy", "start")
			var e := InputEventKey.new(); e.physical_keycode = KEY_S; e.pressed = true; Input.parse_input_event(e)
			await get_tree().create_timer(1.0).timeout
			e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
			await key(KEY_ESCAPE, 0.3); await snap(0.2)
			var was := main.world.hero.position
			main.autosave()
			var before := JSON.stringify(Game.s)
			await main.show_title(); await snap(1.0)
			await main.continue_game()
			await snap(0.8)
			before = JSON.stringify(JSON.parse_string(before), "", true)
			Game.s.playtime = JSON.parse_string(before).playtime
			print("moved to ", was, "  loaded at ", main.world.hero.position, "  same state: ", JSON.stringify(JSON.parse_string(JSON.stringify(Game.s)), "", true) == before)
			await key(KEY_TAB, 0.3); await snap(0.2); await key(KEY_ESCAPE, 0.3)
			print("menu closed: ", main.screen == null, " can walk: ", not main.world.frozen)
			await key(KEY_F11)
	get_tree().quit()
