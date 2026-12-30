class_name Truck
extends Node3D
## The player's truck. Same model as the original game: the chassis and each axle
## are separate bodies joined by spring suspension, the engine turns the wheels and
## tilting turns the chassis. The driving logic runs 40 times a second like the
## original; collisions run at 120 so that fast trucks do not sink into the ramps.

signal nitro_picked_up
signal nitro_used
signal flipped(total: int)
signal flip_failed
signal body_hit(strength: float)
signal tire_hit(surface: String, strength: float)
signal blew_up(at: Vector3)

const STEPS := 3 # physics ticks per step of the driving logic
const LOW_SPEED := 10.0
const ROTATION_ARM := 2.0
const MAX_ROTATION := 1.8
const FORWARD_LIMIT := 31.5
const BACKWARD_LIMIT := 10.5
const NITRO_TIME := 1.0
const NITRO_START_BOOST := 10
const HANDBRAKE := 0.8
const AIR_DRAG := 0.2
const GROUND_DRAG := 0.8
const STUCK_FRAMES := 40
const WATER_SUPPORT := 50.0

class Wheel:
	var body: RigidBody3D
	var state: PhysicsDirectBodyState3D
	var axle: String
	var touching := false
	var normal := Vector3.UP
	var last_velocity := Vector3.ZERO
	var before_step := Vector3.ZERO
	var last_sound := -1.0
	var pieces := {} # pieces of ground touched in the last step
	var visuals: Array[Node3D] = []
	var torque := 0.0
	var force := Vector3.ZERO

var spec: Dictionary
var track: Track

## Controls: throttle -1..1, tilt -1 (nose up) .. +1 (nose down).
var throttle := 0.0
var tilt := 0.0
var allow_drive := false

var chassis: RigidBody3D
var wheels: Array[Wheel] = []
var front: Wheel
var back: Wheel
var middle: Wheel
var speed := 0.0
var engine_rpm := 0.0
var motor_input := 0.0
var flips := 0
var nitros := 0
var wheels_on_ground := 0
var on_ground := false
var wet_speed := -1.0 # speed through water, or -1 when dry

var _state: PhysicsDirectBodyState3D
var _model: Node3D
var _flame: Node3D
var _links: Array = []
var _dt := 0.025
var _tick := 0
var _force := Vector3.ZERO
var _torque := 0.0
var _time := 0.0
var _nitro := 0.0
var _power_angle := 1.0
var _body_touching := false
var _up := Vector3.UP
var _nose := Vector3.RIGHT
var _ground_normal := Vector3.UP
var _last_contact := 0.0
var _last_move := 0.0
var _upside_down := false
var _clean_landing := true
var _bumper_push := false
var _rot_force := Vector3.ZERO
var _stuck := STUCK_FRAMES
var _input_lock_until := -1.0
var _recover_at := -1.0
var _last_velocity := Vector3.ZERO
var _before_step := Vector3.ZERO
var _last_body_sound := -1.0
var _center_local := Vector3.ZERO
var _reach_sq := 1.0
var _joints: Array[Generic6DOFJoint3D] = []
var contact_point := Vector3.ZERO


func setup(truck_spec: Dictionary, on_track: Track) -> void:
	spec = truck_spec
	track = on_track


func _ready() -> void:
	_dt = float(STEPS) / Engine.physics_ticks_per_second
	var at := track.start.global_position
	chassis = _make_body("Chassis", spec.mass, spec.angular_damp, 0.7, false)
	for b in spec.boxes:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[1]
		cs.shape = box
		cs.position = b[0]
		if b.size() > 2:
			cs.rotation_degrees.z = b[2]
		chassis.add_child(cs)
	_center_local = spec.boxes[0][0]
	_reach_sq = (spec.boxes[0][1] * 0.5).length_squared()
	add_child(chassis)
	chassis.global_position = at
	for axle in spec.wheels:
		_make_wheel(axle, at)
	_state = PhysicsServer3D.body_get_direct_state(chassis.get_rid())
	for w in wheels:
		w.state = PhysicsServer3D.body_get_direct_state(w.body.get_rid())
	_build_model()
	reset_physics_interpolation()


func _make_body(n: String, mass: float, angular_damp: float, friction: float, rubber: bool) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.name = n
	b.mass = mass
	b.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	b.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	b.angular_damp = angular_damp
	b.can_sleep = false
	b.axis_lock_linear_z = true
	b.axis_lock_angular_x = true
	b.axis_lock_angular_y = true
	b.collision_layer = 2
	b.collision_mask = 1
	b.contact_monitor = true
	b.max_contacts_reported = 16
	var m := PhysicsMaterial.new()
	m.friction = friction
	m.rough = rubber # rubber: the tyre's own grip always wins
	b.physics_material_override = m
	return b


func _make_wheel(axle: String, at: Vector3) -> void:
	var s: Array = spec.wheels[axle]
	var p := Vector3(s[0].x, s[0].y, 0)
	var w := Wheel.new()
	w.axle = axle
	w.body = _make_body("Wheel" + axle, s[1], s[2], spec.grip, true)
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = TruckSpecs.WHEEL_RADIUS
	cs.shape = ball
	w.body.add_child(cs)
	add_child(w.body)
	w.body.global_position = at + p
	# Suspension: free only along the chassis' vertical, with spring and damper.
	var j := Generic6DOFJoint3D.new()
	j.name = "Suspension" + axle
	add_child(j)
	j.global_position = at + p
	j.node_a = j.get_path_to(chassis)
	j.node_b = j.get_path_to(w.body)
	j.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
	j.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_SPRING, true)
	j.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_SPRING_STIFFNESS, s[3] * TruckSpecs.SPRING_SCALE)
	j.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_SPRING_DAMPING, s[4] * TruckSpecs.DAMPER_SCALE)
	j.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_SPRING_EQUILIBRIUM_POINT, 0.0)
	j.set_flag_z(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
	_joints.append(j)
	wheels.append(w)
	match axle:
		"Front": front = w
		"Back": back = w
		"Middle": middle = w


# ---------- model ----------
func _build_model() -> void:
	var resource := load(spec.model)
	if resource is PackedScene:
		_model = (resource as PackedScene).instantiate()
	elif resource is Mesh:
		_model = Node3D.new()
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = resource
		_model.add_child(mesh_instance)
	else:
		push_error("Unsupported truck model: %s" % spec.model)
		return
	add_child(_model)
	_model.top_level = true
	for w in wheels:
		for side in ["Near", "Far"]:
			var v := _model.find_child(w.axle + side, true, false) as Node3D
			if v:
				w.visuals.append(v)
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_flame = NitroFlame.new()
	_flame.position = spec.flame
	_model.add_child(_flame)
	_flame.visible = false
	_update_model()


func _update_model() -> void:
	_model.global_transform = chassis.get_global_transform_interpolated()
	for w in wheels:
		var t := w.body.get_global_transform_interpolated()
		for v in w.visuals:
			var z := v.global_position.z - _model.global_position.z
			v.global_transform = Transform3D(t.basis, Vector3(t.origin.x, t.origin.y, _model.global_position.z + z))


func _process(_delta: float) -> void:
	_update_model()
	_flame.visible = is_boosting()


# ---------- readings for the rest of the game ----------
func is_boosting() -> bool:
	return _nitro > 0.0


func center() -> Vector3:
	return chassis.global_transform * _center_local


func reach_sq() -> float:
	return _reach_sq


func shown_position() -> Vector3:
	return chassis.get_global_transform_interpolated().origin


func engine_weight() -> float:
	return absf(((0.5 if front.touching else 0.0) + (0.5 if back.touching else 0.0)) * engine_rpm)


func body_on_ground() -> bool:
	return _body_touching


func angle() -> float:
	return chassis.global_rotation.z


# ---------- physics step, in the original order ----------
func _physics_process(_delta: float) -> void:
	_remember_speeds()
	_tick += 1
	if _tick % STEPS != 0:
		return
	_time += _dt
	for w in wheels:
		w.torque = 0.0
		w.force = Vector3.ZERO
	_read_contacts()
	_ground_values()
	_set_drags()
	_upright_when_stuck()
	_bumper_push = speed < LOW_SPEED and wheels_on_ground == 1 and absf(_up.x) > 0.6
	_check_flips()
	_rotate()
	_drive()
	_apply_nitro(1)
	wet_speed = -1.0
	if track.has_water:
		_force += _float(chassis)
		for w in wheels:
			w.force = _float(w.body)
	# These stay on until the next step of the driving logic.
	_before_step = chassis.linear_velocity
	chassis.constant_force = _force
	chassis.constant_torque = Vector3(0, 0, _torque)
	_force = Vector3.ZERO # a bottle picked up in the meantime counts for the next step
	_torque = 0.0
	for w in wheels:
		w.before_step = w.body.linear_velocity
		w.body.constant_force = w.force
		w.body.constant_torque = Vector3(0, 0, w.torque)


## Speeds just before an impact, for sounds and for the wrecks that blow up.
func _remember_speeds() -> void:
	_last_velocity = chassis.linear_velocity
	chassis.set_meta("speed_before", _last_velocity)
	for w in wheels:
		w.last_velocity = w.body.linear_velocity
		w.body.set_meta("speed_before", w.last_velocity)


func _read_contacts() -> void:
	for w in wheels:
		_read_wheel(w)
	var before := _body_touching
	_body_touching = false
	for i in _state.get_contact_count():
		contact_point = _state.get_contact_collider_position(i)
		var c := _state.get_contact_collider_object(i)
		if not (c is Node and c.is_in_group("not_ground")):
			_body_touching = true
		if not before and _time > _last_body_sound + 0.25:
			var v := (_before_step - _state.get_contact_collider_velocity_at_position(i)).length()
			if v >= 3.0:
				_last_body_sound = _time
				body_hit.emit(minf(1.0, v / 10.0))


## The original switched "touching" off whenever a wheel left ANY piece of ground,
## even while already resting on the next one. Its tracks and recordings depend on
## that: across a joint the truck gets less drag and can lift its nose.
func _read_wheel(w: Wheel) -> void:
	var now := {}
	for i in w.state.get_contact_count():
		var c := w.state.get_contact_collider_object(i) as Node
		if c == null:
			continue
		var ground := not c.is_in_group("not_ground")
		if ground:
			w.normal = w.state.get_contact_local_normal(i)
		var key := c.get_instance_id() * 64 + w.state.get_contact_collider_shape(i)
		if now.has(key):
			continue
		now[key] = [ground, i, c]
	for key in now:
		if w.pieces.has(key) or not now[key][0]:
			continue
		w.touching = true
		if _time > w.last_sound + 0.25:
			var c: Node = now[key][2]
			var v := (w.before_step - w.state.get_contact_collider_velocity_at_position(now[key][1])).length()
			if v >= 3.0 and c is PhysicsBody3D and c.physics_material_override:
				w.last_sound = _time
				tire_hit.emit(c.physics_material_override.resource_name, minf(1.0, v / 10.0))
	# At speed a wheel leaves one piece and lands on the next in the same step.
	# Leaving counts last: that is what the speeds in the recordings show.
	for key in w.pieces:
		if not now.has(key):
			w.touching = false
	w.pieces = now


func _ground_values() -> void:
	var sum := Vector3.ZERO
	wheels_on_ground = 0
	for w in wheels:
		if w.touching:
			wheels_on_ground += 1
			sum += w.normal
	on_ground = _body_touching or wheels_on_ground > 0
	if wheels_on_ground > 0:
		_ground_normal = sum.normalized()
		_last_contact = _time


func _set_drags() -> void:
	var d := 0.0
	if not is_boosting():
		d = GROUND_DRAG + (AIR_DRAG - GROUND_DRAG) * 0.5 * (0 if wheels_on_ground == 3 else 2 - wheels_on_ground)
	chassis.linear_damp = d
	for w in wheels:
		w.body.linear_damp = d


## Lying on its roof for a second: a blast puts the truck back on its wheels.
func _upright_when_stuck() -> void:
	if _recover_at > 0.0 and _time >= _recover_at:
		_recover_at = -1.0
		_stop_turning()
		chassis.angular_velocity.z += chassis.angular_damp * 4.2
		_input_lock_until = _time + 0.5
	if not _body_touching:
		_stuck = STUCK_FRAMES
		return
	if _up.y >= -0.5:
		return
	if _stuck > 0:
		_stuck -= 1
		return
	blew_up.emit(chassis.global_position + _up * 1.5)
	chassis.linear_velocity.y += 600.0 * _dt
	_recover_at = _time + 0.2
	_input_lock_until = _time + 0.7
	_clean_landing = false
	_stuck = STUCK_FRAMES
	_stop_turning()
	motor_input = 0.0


func _stop_turning() -> void:
	chassis.angular_velocity = Vector3.ZERO
	for w in wheels:
		w.body.angular_velocity = Vector3.ZERO


func _check_flips() -> void:
	var f := front.touching
	var b := back.touching
	if not _upside_down:
		if _clean_landing and not on_ground and _up.y < -0.8:
			_upside_down = true
	elif _body_touching and not f and not b and _up.y < 0.7:
		_upside_down = false
		_clean_landing = true
		flip_failed.emit()
	elif f and b:
		chassis.angular_velocity *= 0.25
		_upside_down = false
		flips += 1
		collect_nitro()
		flipped.emit(flips)
	if f and b and not _body_touching:
		_clean_landing = true


func _rotate() -> void:
	var rot := clampf(tilt, -1.0, 1.0)
	if absf(rot) > 0.2:
		_last_move = _time
	var spin := -chassis.angular_velocity.z # positive = nose going down
	var force := 6.666667 * _dt
	# After 5 s without tilting, the automatic levelling fades out.
	var idle := _time - _last_move
	var hold := 1.0 if idle < 5.0 else 1.0 - minf(4.0, idle - 5.0) / 4.0
	var basis := chassis.global_basis
	var up := basis.y
	var tail := -basis.x
	var free := _time - _last_contact > 0.2 and (absf(rot) > 0.7 or _up.y < 0.0)
	if not free:
		# The chassis follows the phone's tilt; phone level = truck level.
		rot = Vector3(rot, 1.0 - absf(rot), 0).dot(basis.x) * hold
		force *= 4.0
		chassis.angular_velocity *= 0.93 + 0.07 * (1.0 - hold)
	if _bumper_push:
		force *= 3.0
	if (spin > 0.0 and rot < 0.0) or (spin < 0.0 and rot > 0.0):
		force *= 1.7
	if (spin > MAX_ROTATION and rot > 0.0) or (spin < -MAX_ROTATION and rot < 0.0):
		return
	var push := Vector3(up.x, up.y, 0)
	if not front.touching:
		if _bumper_push:
			force *= 2.0
		_rot_force = push * force * rot
		_push(_rot_force, tail * ROTATION_ARM)
	if back.touching or (front.touching and rot > 0.0):
		return
	_rot_force = -_rot_force
	_push(_rot_force, tail * -ROTATION_ARM)


## A push that changes speed directly, as the original physics engine applied it.
func _push(f: Vector3, arm_from_origin: Vector3) -> void:
	var arm := arm_from_origin - _state.center_of_mass
	chassis.linear_velocity += f
	chassis.angular_velocity += Vector3(0, 0, arm.x * f.y - arm.y * f.x)


func _drive() -> void:
	speed = chassis.linear_velocity.length()
	_nose = chassis.global_basis.x
	_up = chassis.global_basis.y
	if is_boosting() and allow_drive:
		throttle = 1.0
	motor_input = clampf(throttle, -1.0, 1.0) if allow_drive and _time >= _input_lock_until else 0.0
	engine_rpm = absf(motor_input) * spec.rpm_raise + engine_rpm * (1.0 - spec.rpm_raise)
	if is_boosting():
		motor_input = 1.0
		engine_rpm = spec.nitro_rpm
	var reverse := motor_input < 0.0
	var power: float = engine_rpm * 5.333333 * _dt * spec.torque * (-15.0 if reverse else 30.0)
	var limit: float = BACKWARD_LIMIT * spec.backward if reverse else FORWARD_LIMIT * spec.forward
	if not allow_drive:
		for w in wheels:
			w.body.angular_velocity.z *= HANDBRAKE
		return
	_power_angle = 1.0
	if wheels_on_ground > 0 and LOW_SPEED * 0.5 < speed:
		_power_angle = pow(maxf(0.0, _ground_normal.dot(_up)), 3.0)
		engine_rpm *= 0.5 + 0.5 * _power_angle
		power *= _power_angle
	_turn_wheel(back, limit, power * 1.25)
	_turn_wheel(front, limit, power)
	if middle:
		_turn_wheel(middle, limit, power * 0.75)


func _turn_wheel(w: Wheel, limit: float, power: float) -> void:
	var spin := -w.body.angular_velocity.z # positive = rolling forwards
	if (power > 0.0 and limit < spin) or (power < 0.0 and spin < -limit):
		return
	if power < 0.0 and (not on_ground or (speed > 0.0005 and spin > 0.1)):
		w.body.angular_velocity.z *= 0.9
	w.torque = -power


func collect_nitro() -> void:
	nitros += 1
	nitro_picked_up.emit()
	if motor_input <= 0.0 and chassis.linear_velocity.dot(chassis.global_basis.x) <= 5.0:
		return
	_nitro = NITRO_TIME
	nitro_used.emit()
	_apply_nitro(NITRO_START_BOOST)


func _apply_nitro(times: int) -> void:
	if _nitro <= 0.0:
		return
	var ground: float = 0.1533333 * _dt * spec.nitro_bias
	var air: float = 0.1 * _dt * spec.nitro_bias
	var p := (ground if back.touching else air) * 0.7 + (ground if front.touching else air) * 0.3
	p *= _power_angle
	if front.touching and not back.touching:
		p = 0.0
	var f := _nose * (1000.0 * p * times)
	_force += f
	_torque -= (0.4 - _state.center_of_mass.y) * f.x + _state.center_of_mass.x * f.y
	_nitro = maxf(0.0, _nitro - _dt * times)


func _float(b: RigidBody3D) -> Vector3:
	if b.global_position.y >= track.water_y:
		return Vector3.ZERO
	var v := b.linear_velocity
	var spin := -b.angular_velocity.z
	var vx := absf(v.x)
	var damp := 0.96
	if vx > 17.0:
		damp = 0.98
		if v.y < 0.0:
			v.y *= 0.8
	b.linear_velocity = v * damp
	b.angular_velocity *= damp
	if vx > 5.0 or spin > 10.0:
		wet_speed = maxf(wet_speed, vx)
	return Vector3(b.mass * spin * 0.4, b.mass * WATER_SUPPORT if randf() > 0.1 else 0.0, 0)
