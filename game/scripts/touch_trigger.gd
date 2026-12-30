class_name TouchTrigger
extends Marker3D
## An invisible ball that does something when the truck reaches it.

enum Kind { SMALL_BLAST, BIG_BLAST, RESTART, START_MOVERS }

@export var kind := Kind.BIG_BLAST
@export var radius := 2.0
@export var comes_back := false
@export var back_after := 5.0
## Trains, ships and planes that this trigger sets off.
@export var starts: Array[NodePath] = []

var _ready_to_fire := true
var _fired_at := 0.0


## Returns true on the physics step in which the truck sets it off.
func check(center: Vector3, reach_sq: float, now: float) -> bool:
	if _ready_to_fire:
		if global_position.distance_squared_to(center) >= reach_sq + radius * radius:
			return false
		_ready_to_fire = false
		_fired_at = now
		for p in starts:
			var m := get_node_or_null(p)
			if m:
				m.start()
		return true
	if comes_back and now - _fired_at > back_after:
		_ready_to_fire = true
	return false
