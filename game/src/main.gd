class_name Main
extends Node
## Runs the show: swaps between title, ship, space and fights, and carries out dialogue commands.

signal never
var hero_sheet: Texture2D
var busy := false
var world: World
var space: Space
var battle: Battle
var screen: Control            # whichever full-screen menu is open
var layer := CanvasLayer.new()
var root := Control.new()
var hud: Hud
var dialogue: DialogueBox
var tray := DiceTray.new()
var tray_box := CenterContainer.new()
var top := CanvasLayer.new()
var curtain := ColorRect.new()
var shot := TextureRect.new()
var pending: Array[Callable] = []
var auto_battle := false       # used by the playthrough test


func _ready() -> void:
	_controls()
	layer.layer = 20
	add_child(layer)
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	hud = Hud.new(self)
	root.add_child(hud)
	dialogue = DialogueBox.new(self)
	root.add_child(dialogue)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tray_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tray_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_box.add_child(tray)
	root.add_child(tray_box)
	top.layer = 90
	add_child(top)
	shot.set_anchors_preset(Control.PRESET_FULL_RECT)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shot.visible = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wipe.gdshader")
	shot.material = m
	top.add_child(shot)
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color("05060d")
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(curtain)
	if DisplayServer.get_name() != "headless" and Settings.get_value("fullscreen", false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	show_title()


func _controls() -> void:
	for a in [["left", JOY_AXIS_LEFT_X, -1.0, JOY_BUTTON_DPAD_LEFT], ["right", JOY_AXIS_LEFT_X, 1.0, JOY_BUTTON_DPAD_RIGHT], ["up", JOY_AXIS_LEFT_Y, -1.0, JOY_BUTTON_DPAD_UP], ["down", JOY_AXIS_LEFT_Y, 1.0, JOY_BUTTON_DPAD_DOWN]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[1]
		e.axis_value = a[2]
		InputMap.action_add_event(a[0], e)
		var b := InputEventJoypadButton.new()
		b.button_index = a[3]
		InputMap.action_add_event(a[0], b)


func _process(delta: float) -> void:
	if world or space or battle:
		Game.s.playtime = float(Game.s.playtime) + delta


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		Settings.toggle_fullscreen()
		return
	if busy or screen or battle or not (world or space):
		return
	var tab := ""
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		if space and space.back():
			return
		tab = "system"
	elif e is InputEventKey and e.pressed and not e.echo:
		tab = {KEY_TAB: "party", KEY_C: "party", KEY_I: "bag", KEY_J: "quests", KEY_L: "log"}.get(e.physical_keycode, "")
	if tab != "":
		get_viewport().set_input_as_handled()
		open(PauseMenu.new(self, tab))


# ---- Screens and curtains

func open(c: Control) -> void:
	if screen:
		screen.queue_free()
	screen = c
	freeze(true)
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.move_child(tray_box, -1)


func close() -> void:
	if screen:
		screen.queue_free()
		screen = null
	freeze(busy)


func freeze(on: bool) -> void:
	if world: world.frozen = on
	if space: space.frozen = on


func fade(to: float, time := 0.35) -> void:
	var t := create_tween()
	t.tween_property(curtain, "color:a", to, time)
	await t.finished


func clear_stage() -> void:
	for n in [world, space, battle, screen]:
		if n: n.queue_free()
	world = null
	space = null
	battle = null
	screen = null
	pending.clear()


func show_title() -> void:
	busy = true
	clear_stage()
	hud.visible = false
	open(TitleScreen.new(self))
	Sfx.play_music("title")
	fade(0.0, 1.0)


func new_game() -> void:
	await fade(1.0)
	Game.fresh()
	clear_stage()
	open(CreateScreen.new(self))
	fade(0.0)


## Called by the creation screen once the hero is ready.
func begin() -> void:
	await fade(1.0)
	await _dress_hero()
	clear_stage()
	await go_world("understudy", "start")


func continue_game() -> void:
	await fade(1.0)
	if not Game.load_save():
		show_title()
		return
	await _dress_hero()
	clear_stage()
	var p: Dictionary = Game.s.place
	if p.scene == "space":
		await go_space(p.get("planet", ""))
	else:
		await go_world(p.map, p.pos if p.has("pos") else p.get("spawn", "start"))


## Renders the hero's own walking sprite from their 3D model, and keeps it for next time.
func _dress_hero() -> void:
	var look: Dictionary = Game.hero().look
	if DisplayServer.get_name() == "headless":
		hero_sheet = load("res://art/ch_bao.png")
		return
	var file := "user://hero_%s.png" % str(JSON.stringify(look, "", true).hash())
	var img: Image = null
	if FileAccess.file_exists(file):
		img = Image.load_from_file(file)
	if img == null or img.get_width() != Baker.FW * Baker.COLS:
		var note := UI.label("Fitting your uniform...", 22, UI.GOLD, UI.MARQUEE)
		top.add_child(note)
		note.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		note.position.x -= 40
		await get_tree().process_frame
		await get_tree().process_frame
		var b := Baker.new()
		add_child(b)
		img = await b.character(func(): return Rig.new(look))
		b.queue_free()
		note.queue_free()
		img.save_png(file)
	hero_sheet = ImageTexture.create_from_image(img)
	Game.set_meta("hero_sheet", hero_sheet)


func go_world(map: String, start: Variant) -> void:
	busy = true
	await fade(1.0, 0.3)
	clear_stage()
	world = World.new(self, map, start)
	add_child(world)
	move_child(world, 0)
	hud.visible = true
	hud.arrive(Content.maps[map].name)
	await fade(0.0, 0.45)
	autosave()
	busy = false
	await world.arrive()
	if world: world.frozen = busy or screen != null


func go_space(planet := "") -> void:
	busy = true
	await fade(1.0, 0.3)
	clear_stage()
	space = Space.new(self, planet)
	add_child(space)
	move_child(space, 0)
	hud.visible = true
	hud.arrive("The Halfpenny System")
	Sfx.play_music("space")
	await fade(0.0, 0.45)
	autosave()
	busy = false
	space.frozen = false


func autosave() -> void:
	if world:
		Game.s.place = {"scene": "world", "map": world.map_id, "pos": [world.hero.position.x, world.hero.position.y]}
	elif space:
		Game.s.place = {"scene": "space", "planet": space.orbiting}
	if Game.save():
		hud.saved()


# ---- Dialogue and its commands

func talk(id: String) -> void:
	if dialogue.active:
		return
	busy = true
	freeze(true)
	await dialogue.run(id)
	busy = false
	while not pending.is_empty():
		var c: Callable = pending.pop_front()
		await c.call()
	if not dialogue.active and not busy:
		freeze(screen != null)


func show_check(title: String, r: Dictionary) -> void:
	await tray.show_check(title, r)
	await get_tree().create_timer(0.35).timeout
	tray.visible = false


func command(c: Array) -> void:
	match c[0]:
		"flag": Game.set_flag(c[1])
		"quest": Game.quest(c[1], int(c[2]))
		"log": Game.log_entry(c[1])
		"sound": Sfx.play(c[1])
		"item":
			Sfx.play("pickup")
			Game.give(c[1], int(c[2]) if c.size() > 2 else 1)
		"take": Game.take(c[1], int(c[2]) if c.size() > 2 else 1)
		"xp": announce(Game.add_xp(int(c[1])))
		"heal":
			Game.heal_all()
			Sfx.play("heal")
			Game.toast.emit("Everyone is fully healed", UI.GOOD)
		"hurt":
			var u := Game.hero()
			u.hp = maxi(1, int(u.hp) - int(c[1]))
			Sfx.play("hit")
			Game.toast.emit("%s takes %d damage" % [u.name, int(c[1])], UI.BAD)
			Game.changed.emit()
		"save": autosave()
		"travel": pending.append(func(): await go_world(c[1], c[2]))
		"space": pending.append(func(): await go_space())
		"build": pending.append(func(): open(BuildScreen.new(self)))
		"rehearse": pending.append(func(): open(RehearsalScreen.new(self)))
		"credits": pending.append(func(): open(EndingScreen.new(self)))
		"fight": pending.append(_story_fight.bind(c[1]))
		_: push_error("Unknown command: %s" % [c])


func _story_fight(id: String) -> void:
	await fight(id)
	if id == "boss":
		await talk("ending")


func announce(ups: Array) -> void:
	if not ups.is_empty():
		Sfx.play("level")
		Game.toast.emit("Level up! Press Tab to choose skills", UI.GOLD)


## Pays for a room, cuts to its first morning, and lets the story move on.
func build_room(id: String) -> void:
	busy = true
	for m in Content.data.rooms[id].cost:
		Game.take(m, int(Content.data.rooms[id].cost[m]))
	await fade(1.0)
	close()
	Sfx.play("drill")
	Game.s.rooms.append(id)
	Game.set_flag("rooms_built")
	if world:
		var b: Array = world.map.spawns.bay
		world.hero.position = Vector2(float(b[0]) + 0.5, float(b[1]) + 0.5) * 32
	await get_tree().create_timer(0.7).timeout
	Sfx.play("stamp")
	await fade(0.0, 0.8)
	match id:
		"workshop":
			var w: String = {"breacher": "bellbreaker", "marksman": "quiet_long", "fixer": "tide_torch"}[Game.hero()["class"]]
			Game.give(w)
			Game.equip(Game.hero(), w)
			Game.toast.emit("Equipped " + Content.item(w).name, UI.GOOD)
		"infirmary":
			Game.give("cold_weave")
			Game.give("jolt", 2)
			Game.heal_all()
	Game.quest("room", 3)
	autosave()
	await talk("room_" + id)
	busy = true
	freeze(true)
	await get_tree().create_timer(1.2).timeout
	await talk("alarm")
	autosave()


# ---- Fights

## Plays a fight and its review. Losing offers a retry, so this always returns with a win.
func fight(id: String, first := false, rehearsal := false) -> bool:
	busy = true
	freeze(true)
	var enc: Dictionary = Content.data.encounters[id]
	var before := Game.s.duplicate(true)
	while true:
		await _shatter()
		var place: Node = world if world else space
		if place: _hide(place, true)
		hud.visible = false
		battle = Battle.new(enc)
		battle.autoplay = auto_battle
		if first:
			for u in battle.model.alive(1): u.time += 22.0
		add_child(battle)
		curtain.color.a = 1.0
		shot.visible = false
		fade(0.0, 0.3)
		if first: battle.say("[color=#8fe0d8]You struck first. They're slow to answer.[/color]")
		var won: bool = await battle.run()
		if won:
			for u in Game.party():
				u.hp = maxi(int(u.hp), int(ceil(Rules.stats(u).hp * 0.25)))
			var res := ResultScreen.new(self, id, battle.model, rehearsal)
			root.add_child(res)
			res.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await res.done
			await fade(1.0, 0.3)
			res.queue_free()
			_end_fight(place)
			fade(0.0, 0.4)
			busy = false
			return true
		var lost := DefeatScreen.new()
		root.add_child(lost)
		lost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pick: String = await lost.done
		await fade(1.0, 0.3)
		lost.queue_free()
		if pick == "load":
			continue_game()
			await never
		Game.s = before.duplicate(true)
		if pick == "story": Game.s.difficulty = "story"
		Game.heal_all()
		battle.queue_free()
		battle = null
	return false


func _end_fight(place: Node) -> void:
	battle.queue_free()
	battle = null
	if place:
		_hide(place, false)
		if place is World:
			place.cam.make_current()
			Sfx.play_music(place.map.music)
		else:
			Sfx.play_music("space")
	hud.visible = true


func _hide(place: Node, on: bool) -> void:
	place.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	place.visible = not on
	for c in place.get_children():
		if c is CanvasLayer: c.visible = not on


func _shatter() -> void:
	Sfx.play("enter")
	Sfx.play_music("")
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	shot.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	shot.visible = true
	var m: ShaderMaterial = shot.material
	m.set_shader_parameter("shot", shot.texture)
	var t := create_tween()
	t.tween_method(func(k: float): m.set_shader_parameter("k", k), 0.0, 1.0, 0.85).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await t.finished
