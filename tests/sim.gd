extends Node
# Plays every encounter many times with both sides on autopilot, to check balance.
func _ready() -> void: _go.call_deferred()
func _go() -> void:
	var C = Content; var G = Game
	var n := 120
	for a in OS.get_cmdline_user_args(): if a.is_valid_int(): n = int(a)
	for cls in ["breacher", "marksman", "fixer"]:
		for step in [["moor_drones", 1], ["moor_bailiff", 1], ["vault_squall", 2], ["vault_patrol", 2], ["vault_guard", 2], ["cargo_drones", 3], ["boss", 3]]:
			var wins := 0; var turns := 0.0; var hp := 0.0; var stars := 0.0
			for i in n:
				G.fresh()
				G.create_hero({"name": "T", "class": cls, "background": "clerk", "attrs": {"grit": 1, "aim": 1, "wits": 1, "nerve": 1, "charm": 1}, "look": {}})
				G.s.party = ["hero", "bao", "wren", "idris"]
				G.add_xp(Rules.XP_LEVELS[step[1]])
				for u in G.party():
					for id in G.skill_tree(u): G.learn(u, id)
				G.heal_all()
				var m := BattleModel.new()
				var e: Dictionary = C.data.encounters[step[0]]
				m.setup(G.party(), e.enemies, {"seed": i * 77 + 5, "stage": e.stage, "story": "story" in OS.get_cmdline_user_args()})
				while m.winner() < 0 and m.turn < 300:
					m.next_turn()
					var guard := 0
					while m.active.hp > 0 and m.active.ap > 0 and m.winner() < 0 and guard < 8:
						guard += 1
						var c := m.choose()
						if c.is_empty(): break
						m.act(c.id, c.target)
					m.end_turn()
				if m.winner() == 0:
					wins += 1
					stars += m.review().stars
				turns += m.turn
				var h := 0.0; var mx := 0.0
				for u in m.units: if u.side == 0: h += u.hp; mx += u.max
				hp += h / mx
			print("%-9s %-13s win %3d%%  turns %4.1f  hp left %2d%%  stars %.1f" % [cls, step[0], wins * 100 / n, turns / n, hp * 100 / n, stars / maxf(wins, 1)])
	get_tree().quit()
