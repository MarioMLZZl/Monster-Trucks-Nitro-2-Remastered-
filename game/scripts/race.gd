class_name Race
extends Node3D
## Everything that is in the world during one race: track, truck, rival, camera
## and effects. Rebuilt from scratch for every start.

signal finished
signal fell

var track: Track
var truck: Truck
var rival: Rival
var camera: RaceCamera
var time := 0.0
var running := false
var over := false
var scene := ""

var _physics_time := 0.0
var _exhaust: Fx
var _dirt: Fx
var _sparks: Fx
var _water: Fx
var _small: Fx
var _big: Fx


func setup(index: int, sprint: int) -> void:
	add_to_group("race")
	scene = GameData.TRACKS[index][1]
	track = (load(GameData.scene_path(index)) as PackedScene).instantiate()
	add_child(track)
	truck = Truck.new()
	truck.setup(GameData.truck(index), track)
	add_child(truck)
	rival = Rival.new()
	add_child(rival)
	rival.setup(scene, sprint, GameData.truck(index), index)
	camera = RaceCamera.new()
	camera.truck = truck
	camera.track = track
	add_child(camera)
	camera.current = true
	camera.snap()
	var audio := TruckAudio.new()
	audio.truck = truck
	truck.add_child(audio)
	_exhaust = _fx("exhaust"); _dirt = _fx("dirt"); _sparks = _fx("sparks")
	_water = _fx("water"); _small = _fx("small_blast"); _big = _fx("big_blast")
	truck.blew_up.connect(func(at): blast(at, false))
	truck.body_hit.connect(func(v): Sound.any(["contact_basic_01", "contact_basic_02", "contact_basic_03"], v))
	truck.tire_hit.connect(Sound.tire)
	apply_quality()


func apply_quality() -> void:
	(track.get_node("Sun") as DirectionalLight3D).shadow_enabled = Save.shadows


func _fx(kind: String) -> Fx:
	var f := Fx.make(kind)
	add_child(f)
	return f


func blast(at: Vector3, big: bool) -> void:
	var f := _big if big else _small
	f.global_position = at
	f.restart()
	Sound.play("explosion_huge_02" if big else "explosion_huge_01")


func go() -> void:
	running = true
	truck.allow_drive = true
	truck.throttle = 1.0


func player_x() -> float:
	return truck.shown_position().x


func leading() -> bool:
	return not rival.leading(time, player_x())


func _physics_process(delta: float) -> void:
	_physics_time += delta
	if Engine.get_physics_frames() % Truck.STEPS != 0:
		return
	for b in track.bottles:
		if b.check(truck.center(), truck.reach_sq(), _physics_time):
			truck.collect_nitro()
	for t in track.triggers:
		if t.check(truck.center(), truck.reach_sq(), _physics_time):
			match t.kind:
				TouchTrigger.Kind.SMALL_BLAST: blast(t.global_position, false)
				TouchTrigger.Kind.BIG_BLAST: blast(t.global_position, true)
				TouchTrigger.Kind.RESTART:
					if running and not over:
						fell.emit()
	if running and not over:
		var nose: float = truck.center().x + truck.spec.boxes[0][1].x * 0.5 * absf(truck.chassis.global_basis.x.x)
		if nose >= track.finish.global_position.x - track.finish_half_width:
			over = true
			finished.emit()
	_effects()


func _effects() -> void:
	var c := truck.chassis.global_transform
	_exhaust.global_position = c * (truck.spec.exhaust as Vector3)
	_exhaust.emitting = truck.speed < 15.0
	_dirt.global_position = c * (truck.spec.dirt as Vector3)
	_dirt.emitting = truck.back.touching and truck.speed < 10.0 and truck.motor_input > 0.2
	_sparks.global_position = truck.contact_point
	_sparks.emitting = truck.body_on_ground() and truck.speed > 1.0
	_water.global_position = Vector3(c.origin.x, track.water_y, c.origin.z)
	_water.emitting = truck.wet_speed >= 0.0


func _process(delta: float) -> void:
	if running and not over:
		time += delta
	if running:
		rival.tick(delta, player_x())
	camera.follow(delta)
