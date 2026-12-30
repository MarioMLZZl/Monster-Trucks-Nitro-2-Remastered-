extends Node
## Music, voices and effects. Every sound is one of the supplied recordings.

const DIR := "res://assets/audio/"
const TIRE_SOUNDS := {
	"object_material_wood": ["collision_wood_01"],
	"object_material_tree": ["collision_tree_01"],
	"object_material_metal_huge": ["collision_metal_huge_01", "collision_metal_huge_02"],
	"object_material_metal_hollow": ["collision_metal_hollow_01", "collision_metal_hollow_02"],
	"object_material_metal_thin": ["collision_metal_plate_03", "collision_metal_plate_04"],
	"object_material_metal_pipe": ["collision_metal_rail_02"],
	"object_material_metal_carwreck": ["contact_heavy_02", "contact_heavy_03", "contact_heavy_01"],
}

var _music := AudioStreamPlayer.new()
var _voice := AudioStreamPlayer.new()
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _tween: Tween
var _playing := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	add_child(_voice)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	apply()


func apply() -> void:
	AudioServer.set_bus_mute(0, not Save.sound)


func stream(name: String, loop := false) -> AudioStream:
	var key := name + ("*" if loop else "")
	if _cache.has(key):
		return _cache[key]
	var s: AudioStream = null
	for ext in [".wav", ".mp3"]:
		if ResourceLoader.exists(DIR + name + ext):
			s = load(DIR + name + ext)
			break
	if s == null:
		push_error("Sound missing: " + name)
	elif loop:
		s = s.duplicate()
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		elif s is AudioStreamMP3:
			s.loop = true
	_cache[key] = s
	return s


func play(name: String, volume := 1.0, pitch := 1.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = stream(name)
	p.volume_linear = volume
	p.pitch_scale = pitch
	p.play()


func any(names: Array, volume := 1.0) -> void:
	play(names.pick_random(), volume)


func say(name: String) -> void:
	_voice.stream = stream(name)
	_voice.play()


func tire(surface: String, volume: float) -> void:
	if TIRE_SOUNDS.has(surface):
		any(TIRE_SOUNDS[surface], volume)


func music(name: String, volume := 0.5, fade := 0.9) -> void:
	if _playing == name:
		return
	_playing = name
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if _music.playing:
		_tween.tween_property(_music, "volume_linear", 0.0, fade * 0.5)
	if name == "":
		_tween.tween_callback(_music.stop)
		return
	_tween.tween_callback(func():
		_music.stream = stream(name, true)
		_music.volume_linear = 0.0
		_music.play())
	_tween.tween_property(_music, "volume_linear", volume, fade)
