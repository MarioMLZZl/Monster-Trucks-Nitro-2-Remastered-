class_name Prop
extends RigidBody3D
## Loose object on the track: barrel, tyre, tree, wreck. Rests until something
## touches it. Some make a noise when hit and some wrecks blow up.

## Sounds from soft to hard.
@export var hit_sounds: PackedStringArray = []
@export var hit_volume := 1.0
@export var explodes := false
@export var kick := Vector3.ZERO
@export var random_kick := Vector3.ZERO
@export var kick_strength := 0.5

## Scenery it ignores: the pieces it is hinged to.
@export var passes_through: Array[NodePath] = []

const MIN_HIT := 4.0
const MAX_HIT := 15.0
static var _last_sound := 0

var _exploded := false
var _before := Vector3.ZERO


func _ready() -> void:
	for p in passes_through:
		add_collision_exception_with(get_node(p))
	_rest()
	if explodes or not hit_sounds.is_empty():
		contact_monitor = true
		max_contacts_reported = 4
		body_entered.connect(_on_hit)
	else:
		set_physics_process(false)


## Bodies wake up when they enter the world, so hold them still for a moment and
## then release them asleep: they stay put until something touches them.
func _rest() -> void:
	freeze = true
	for i in 3:
		await get_tree().physics_frame
	freeze = false
	sleeping = true


func _physics_process(_delta: float) -> void:
	_before = linear_velocity


func _on_hit(other: Node) -> void:
	var v := Vector3.ZERO
	if other.has_meta("speed_before"):
		v = other.get_meta("speed_before")
	elif other is RigidBody3D:
		v = other.linear_velocity
	var hit := v - _before
	if not hit_sounds.is_empty():
		var f := minf(MAX_HIT, hit.length() * hit_volume)
		var now := Time.get_ticks_msec()
		if f >= MIN_HIT and now - _last_sound > 100:
			var k := (f - MIN_HIT) / (MAX_HIT - MIN_HIT)
			Sound.play(hit_sounds[mini(hit_sounds.size() - 1, int(k * 0.99 * hit_sounds.size()))], 0.8 + 0.2 * k)
			_last_sound = now
	if explodes and not _exploded:
		_exploded = true
		var f := hit + kick + random_kick * Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		var at := (((other as Node3D).global_position if other is RigidBody3D else global_position) + global_position * 2.0) / 3.0
		apply_force(f * kick_strength, at - global_position)
		get_tree().call_group("race", "blast", at, true)
