class_name Settings
## Preferences that belong to the computer rather than to a save file.

const FILE := "user://settings.cfg"


static func get_value(key: String, fallback: Variant) -> Variant:
	var c := ConfigFile.new()
	c.load(FILE)
	return c.get_value("general", key, fallback)


static func set_value(key: String, v: Variant) -> void:
	var c := ConfigFile.new()
	c.load(FILE)
	c.set_value("general", key, v)
	c.save(FILE)


static func toggle_fullscreen() -> void:
	var on := DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	set_value("fullscreen", on)
