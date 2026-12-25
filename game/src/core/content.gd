extends Node
## Loads every content pack. The base game is just the first pack, so expansions load the same way.

const PACKS := ["res://content/base"]
var data := {}
var maps := {}
var packs := []


func _init() -> void:
	for p in PACKS:
		load_pack(p)
	# Players' own packs live beside their saves.
	var dir := DirAccess.open("user://packs")
	if dir:
		for d in dir.get_directories():
			load_pack("user://packs/" + d)


func load_pack(path: String) -> void:
	var pack = read_json(path + "/pack.json")
	if pack == null:
		return
	packs.append(pack.id)
	for f in pack.get("files", []):
		var j = read_json(path + "/" + f)
		if j == null:
			continue
		for section in j:
			if j[section] is Dictionary:
				if not data.has(section):
					data[section] = {}
				data[section].merge(j[section], true)
			else:
				data[section] = j[section]
	for f in pack.get("maps", []):
		var m = read_json(path + "/maps/" + f)
		if m != null:
			maps[f.get_basename()] = m


func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Missing content file: " + path)
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("%s line %d: %s" % [path, j.get_error_line(), j.get_error_message()])
		return null
	return j.data


func has(section: String, id: String) -> bool:
	return data.has(section) and data[section].has(id)


func get_def(section: String, id: String) -> Dictionary:
	if not has(section, id):
		push_error("Unknown %s: %s" % [section, id])
		return {}
	return data[section][id]


func skill(id: String) -> Dictionary: return get_def("skills", id)
func item(id: String) -> Dictionary: return get_def("items", id)
func cls(id: String) -> Dictionary: return get_def("classes", id)
func enemy(id: String) -> Dictionary: return get_def("enemies", id)
