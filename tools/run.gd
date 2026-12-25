extends SceneTree
# Runs a script as a node once the game's autoloads exist:
#   godot --headless -s ../tools/run.gd -- ../tests/sim.gd [args]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	await process_frame
	var script: GDScript = load("res://" + OS.get_cmdline_user_args()[0])
	if script == null or not script.can_instantiate():
		quit(1)
		return
	root.add_child(script.new())
