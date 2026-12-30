class_name TruckAudio
extends Node
## Engine, tyres and wind, with the same switching logic as the original.

const ENGINE_VOLUME := 0.5

var truck: Truck
var _engine := AudioStreamPlayer.new()
var _extra := AudioStreamPlayer.new()
var _ground := AudioStreamPlayer.new()
var _wind := AudioStreamPlayer.new()
var _water := AudioStreamPlayer.new()
var _running := false
var _started := 0.0
var _clock := 0.0
var _next := 0.0
var _current := ""


func _ready() -> void:
	for p in [_engine, _extra, _ground, _wind, _water]:
		add_child(p)
	_engine.volume_linear = ENGINE_VOLUME
	_extra.volume_linear = 0.6
	for l in [[_ground, "tires_movement_dirt"], [_wind, "wind_02"], [_water, "water_splash"]]:
		l[0].stream = Sound.stream(l[1], true)
		l[0].volume_linear = 0.0
		l[0].play()


func _play(kind: String, loop: bool) -> void:
	_current = kind
	_engine.stream = Sound.stream(truck.spec.sounds + kind, loop)
	_engine.pitch_scale = 1.0 + truck.spec.pitch
	_engine.play()


func _once(name: String, pitch := 1.0) -> void:
	_extra.stream = Sound.stream(name)
	_extra.pitch_scale = pitch
	_extra.play()


func _process(delta: float) -> void:
	_clock += delta
	var v := truck.speed
	_ground.volume_linear = minf(1.0, remap(v, 2, 40, 0.3, 1.25)) * 0.7 if truck.on_ground and v > 2.0 else 0.0
	_wind.volume_linear = clampf(remap(v, 25, 60, 0, 0.65), 0, 0.65)
	var splash := 0.0
	if truck.wet_speed >= 0.0:
		splash = minf(1.0, 0.5 + truck.wet_speed / 20.0) if truck.wet_speed > 5.0 else 0.4
	_water.volume_linear = move_toward(_water.volume_linear, splash, delta * (8.0 if splash > 0.0 else 2.0))
	if _clock < _next:
		return
	_next = _clock + 0.12
	var bend: float = truck.spec.pitch
	if truck.motor_input >= 0.0 and truck.engine_rpm > 0.2:
		if not _running:
			_play("Acceleration", false)
			_started = _clock
			if truck.on_ground:
				_once("tires_acceleration_skid_dirt_02")
		elif not _engine.playing or (_current == "Acceleration" and _engine.get_playback_position() > _engine.stream.get_length() - 0.5):
			_play("FullSpeed", true)
		else:
			_engine.pitch_scale = maxf(0.2, 1.35 - 0.4 * truck.engine_weight() + bend)
		_running = true
	elif _running:
		_engine.stop()
		_once(truck.spec.sounds + ("ReleaseLow" if _clock - _started < 0.7 else "ReleaseHigh"), 1.0 + bend)
		_running = false
	elif not _engine.playing:
		_play("Idle", true)
	if truck.is_boosting():
		_engine.pitch_scale = 1.2 + bend
