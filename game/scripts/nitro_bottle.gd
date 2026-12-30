class_name NitroBottle
extends Node3D
## Nitro bottle: spins until the truck reaches it, then comes back after a while.

@export var radius := 0.8
@export var comes_back := true
@export var back_after := 2.0

var available := true
var _taken_at := 0.0

@onready var _anim: AnimationPlayer = get_node_or_null("AnimationPlayer")


func _ready() -> void:
	_idle(randf())


func _idle(phase := 0.0) -> void:
	if _anim and _anim.has_animation(&"nitro/idle"):
		_anim.play(&"nitro/idle")
		_anim.seek(phase * _anim.current_animation_length)


## Returns true on the physics step in which the truck picks the bottle up.
func check(center: Vector3, reach_sq: float, now: float) -> bool:
	if available:
		if global_position.distance_squared_to(center) >= reach_sq + radius * radius:
			return false
		available = false
		_taken_at = now
		if _anim and _anim.has_animation(&"nitro/get"):
			_anim.play(&"nitro/get")
			_anim.animation_finished.connect(func(_a): if not available: hide(), CONNECT_ONE_SHOT)
		else:
			hide()
		return true
	if comes_back and now - _taken_at > back_after:
		available = true
		show()
		if _anim and _anim.has_animation(&"RESET"):
			_anim.play(&"RESET")
			_anim.advance(0)
		_idle()
	return false
