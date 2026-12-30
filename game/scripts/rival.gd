class_name Rival
extends Node3D
## The opponent: plays back an original recording (one per sprint). As in the
## original it eases off when well ahead of the player and pushes when behind.

const RUBBER := 0.15

var recording := PackedFloat32Array() # time, x, y, angle
var count := 0
var finished := false
var finish_time := INF

var _z := 0.0
var _clock := 0.0
var _index := 0
var _speed := 0.955
var _playback := 0.955
var _time := 0.0
var _material: ShaderMaterial
var _follow := 0


## An original recording as [time, x, y, angle] * n, preceded by its z.
static func read(scene: String, sprint: int) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	var b := FileAccess.get_file_as_bytes("res://tracks/ghosts/%s_%d.bytes" % [scene.to_lower(), clampi(sprint, 1, 3) - 1])
	if b.size() < 24:
		push_error("Rival recording missing: " + scene)
		return r
	r.append(b.decode_float(4))
	for i in b.decode_s32(0):
		var p := 8 + i * 16
		r.append_array([b.decode_float(p), -b.decode_float(p + 4), b.decode_float(p + 8), -b.decode_float(p + 12)])
	return r


func setup(scene: String, sprint: int, spec: Dictionary, track_number: int) -> void:
	var r := read(scene, sprint)
	if r.is_empty():
		return
	_z = r[0]
	recording = r.slice(1)
	count = recording.size() / 4
	_speed = 0.955 - 0.01 * track_number / 23.0
	_playback = _speed
	_build_model(spec)
	_material.set_shader_parameter("presence", 0.12)
	_apply(0.0)


func _build_model(spec: Dictionary) -> void:
	var model := (load(spec.model) as PackedScene).instantiate() as Node3D
	add_child(model)
	_material = ShaderMaterial.new()
	var m := _material
	m.shader = load("res://shaders/rival.gdshader")
	m.render_priority = 1
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for axle in spec.wheels:
		for side in ["Near", "Far"]:
			var w := model.find_child(axle + side, true, false) as Node3D
			if w:
				w.position.y += TruckSpecs.sag(spec, axle)


func duration() -> float:
	return recording[(count - 1) * 4] if count > 0 else 0.0


func tick(dt: float, player_x: float) -> void:
	_time += dt
	_material.set_shader_parameter("presence", clampf(absf(player_x - global_position.x) / 7.0, 0.12, 1.0))
	if finished or count < 2:
		return
	_clock += dt * _playback
	var d := (player_x - global_position.x) / 35.0 # positive: the rival is behind
	if d > 0.0:
		d = 0.0 if d < 0.15 else minf(1.0, d) * RUBBER
	else:
		d = 0.0 if d > -0.3 else maxf(-1.0, d) * RUBBER * 1.5
	_playback = _speed + d
	_apply(_clock)
	if _clock >= duration():
		finished = true
		finish_time = _time


## Finish time, worked out from the rest of the recording if still on the way.
func expected_finish() -> float:
	if finished or count < 2:
		return finish_time
	return _time + (duration() - _clock) / _playback


func leading(race_time: float, player_x: float) -> bool:
	if finished:
		return finish_time < race_time
	return count > 1 and global_position.x > player_x


func _apply(time: float) -> void:
	while _index < count - 2 and recording[(_index + 1) * 4] <= time:
		_index += 1
	var a := _index * 4
	var b := mini(_index + 1, count - 1) * 4
	var span := recording[b] - recording[a]
	var u := clampf((time - recording[a]) / span, 0, 1) if span > 1e-5 else 1.0
	global_position = Vector3(lerpf(recording[a + 1], recording[b + 1], u), lerpf(recording[a + 2], recording[b + 2], u), _z)
	rotation.z = lerp_angle(deg_to_rad(recording[a + 3]), deg_to_rad(recording[b + 3]), u)


## Angle and speed the recording had around this place (for the test driver).
## Follows the recorded path forwards, because some tracks double back.
func sample(at: Vector3, ahead: int) -> Vector2:
	var best := INF
	var from := maxi(0, _follow - 20)
	for i in range(from, mini(count, _follow + 100)):
		var d := Vector2(recording[i * 4 + 1] - at.x, recording[i * 4 + 2] - at.y).length_squared()
		if d < best:
			best = d
			_follow = i
	var k := _follow
	var mps := 99.0
	if k > 8 and k < count - 9:
		var a := (k - 8) * 4
		var b := (k + 8) * 4
		mps = Vector2(recording[b + 1] - recording[a + 1], recording[b + 2] - recording[a + 2]).length() / maxf(0.01, recording[b] - recording[a])
	return Vector2(deg_to_rad(recording[mini(count - 1, k + ahead) * 4 + 3]), mps)
