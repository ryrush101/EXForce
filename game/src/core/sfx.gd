extends Node
## Music with crossfades, plus a small pool of players for effects.

var music := AudioStreamPlayer.new()
var fading := AudioStreamPlayer.new()
var pool: Array[AudioStreamPlayer] = []
var current := ""
var music_volume := 0.7
var sound_volume := 0.9
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for p in [music, fading]:
		add_child(p)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		music_volume = c.get_value("audio", "music", 0.7)
		sound_volume = c.get_value("audio", "sound", 0.9)


func store() -> void:
	var c := ConfigFile.new()
	c.load("user://settings.cfg")
	c.set_value("audio", "music", music_volume)
	c.set_value("audio", "sound", sound_volume)
	c.save("user://settings.cfg")
	music.volume_db = linear_to_db(maxf(music_volume, 0.001))


func stream(id: String) -> AudioStream:
	if not _cache.has(id):
		var p := "res://audio/%s.ogg" % id
		_cache[id] = load(p) if ResourceLoader.exists(p) else null
	return _cache[id]


func play(id: String, pitch := 1.0, volume := 1.0) -> void:
	var s := stream(id)
	if s == null:
		return
	for p in pool:
		if not p.playing:
			p.stream = s
			p.pitch_scale = pitch
			p.volume_db = linear_to_db(maxf(sound_volume * volume, 0.001))
			p.play()
			return


func play_music(id: String) -> void:
	if id == current:
		return
	current = id
	var old := music
	music = fading
	fading = old
	var s := stream(id)
	if s is AudioStreamOggVorbis:
		s.loop = true
	music.stream = s
	music.volume_db = -50
	if s:
		music.play()
	var t := create_tween().set_parallel()
	t.tween_property(music, "volume_db", linear_to_db(maxf(music_volume, 0.001)), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	t.tween_property(fading, "volume_db", -60.0, 1.1)
	t.chain().tween_callback(fading.stop)
