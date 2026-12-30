class_name RaceCamera
extends Camera3D
## The original race camera: side view, zooms out with speed, looks ahead,
## is attracted by the track's camera spots and keeps the horizon level when
## the phone is tilted.

const OFFSET := Vector3(-3, -0.5, 7)
const OFFSET_BY_DISTANCE := Vector3(-0.05, 0, 0.8)
const LOOK_AHEAD := 5.0
const SPEED_LOOK := Vector2(3, 8)
const SPEED_ZOOM := 20.0
const STEP := 0.025 # the filters were tuned for 40 updates per second

var truck: Truck
var track: Track
var device_roll := 0.0

var _distance := 10.0
var _min_y := -INF
var _roll := 0.0
var _pos := Vector3.ZERO
var _look_speed := Vector2.ZERO


func _init() -> void:
	fov = 50.0
	near = 0.5
	far = 1200.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func snap() -> void:
	_min_y = track.water_y + 2.0 if track.has_water else -INF
	_distance = OFFSET.z
	_look_speed = Vector2.ZERO
	_roll = 0.0
	_pos = _wanted(truck.shown_position(), Vector2.ZERO, 0.0)
	look_at_from_position(_pos, truck.shown_position() + Vector3(LOOK_AHEAD, 0, 0))


func _wanted(t: Vector3, dir: Vector2, s: float) -> Vector3:
	var w := t + OFFSET + OFFSET_BY_DISTANCE * _distance
	if dir.y < 0.0:
		w.y -= dir.y * s * 8.0
	return w


func follow(dt: float) -> void:
	if dt <= 0.0:
		return
	var n := dt / STEP
	var target := truck.shown_position()
	var v := truck.chassis.linear_velocity
	var mag := v.length()
	var dir := Vector2(v.x, v.y) / mag if mag > 0.001 else Vector2.ZERO
	var s := clampf(mag * 0.03, 0, 1)
	var quick := 1.0 - pow(0.8, n)
	_distance = lerpf(_distance, OFFSET.z + SPEED_ZOOM * s, quick)
	var wanted := _wanted(target, dir, s)
	_pos = _pos.lerp(wanted, quick)
	_pos.y = maxf(_pos.y, _min_y)
	var keep := pow(0.85, n)
	_look_speed = (dir * SPEED_LOOK * s * 2.0).lerp(_look_speed, keep)
	var look := target + Vector3(LOOK_AHEAD + _look_speed.x, _look_speed.y if _look_speed.y < 0.0 else -_look_speed.y * 0.4, 0)
	for spot in track.spots:
		var d := spot.global_position - wanted
		if not spot.use_height:
			d.y = 0.0
		if d.length_squared() >= 4.0 * spot.radius * spot.radius:
			continue
		var w := spot.power
		if d.length() > spot.radius:
			w *= 1.0 - (d.length() - spot.radius) / spot.radius
		if spot.pulls_camera:
			_pos = wanted.lerp(spot.global_position, w)
			_pos.y = maxf(_pos.y, _min_y)
		break
	_roll = lerpf(device_roll, _roll, keep)
	var up := Vector3.UP.lerp(Vector3.RIGHT if _roll > 0.0 else Vector3.LEFT, absf(_roll))
	look_at_from_position(_pos, _keep_in_view(look, target), up)


## On near-vertical launches the original let the truck leave the top of the
## picture. Raise the view just enough to keep it inside.
func _keep_in_view(look: Vector3, target: Vector3) -> Vector3:
	var flat := Vector2(target.x - _pos.x, target.z - _pos.z).length()
	var to_truck := atan2(target.y + 1.0 - _pos.y, flat)
	var ahead := Vector2(look.x - _pos.x, look.z - _pos.z).length()
	var to_look := atan2(look.y - _pos.y, ahead)
	var excess := to_truck - to_look - deg_to_rad(fov * 0.5 * 0.62)
	if excess > 0.0:
		look.y = _pos.y + tan(to_look + excess) * ahead
	return look
