extends SceneTree
# Compiles every script in the game and reports problems.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	await process_frame
	var bad := 0
	for d in ["core", "ui", "world", "space", "battle", "art"]:
		for f in DirAccess.get_files_at("res://src/" + d):
			if f.ends_with(".gd"):
				var s = load("res://src/%s/%s" % [d, f])
				if s == null or not s.can_instantiate(): bad += 1; print("BROKEN ", f)
	print("scripts broken: ", bad)
	quit(bad)
