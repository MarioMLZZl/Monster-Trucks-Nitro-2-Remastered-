class_name Mover
extends AnimatableBody3D
## Train, ship or plane that sets off when the truck passes its trigger.

## Movement along its own axes, in metres per second.
@export var velocity := Vector3.ZERO
## Stops after this many seconds (0 = never).
@export var duration := 0.0

var _left := 0.0
var _moving := false


func _init() -> void:
	sync_to_physics = false


func start() -> void:
	_moving = true
	_left = duration if duration > 0.0 else INF


func _physics_process(delta: float) -> void:
	if not _moving:
		return
	global_position += global_basis.orthonormalized() * velocity * delta
	_left -= delta
	if _left <= 0.0:
		_moving = false
