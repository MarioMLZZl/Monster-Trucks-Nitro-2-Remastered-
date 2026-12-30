@tool
class_name Track
extends Node3D
## One race track. Built from the original level data by tools/build_track.gd,
## and safe to edit by hand: move the scenery, bottles, Start and Finish freely.
## The race runs towards +X, seen from +Z.

@export var sun_color := Color(1, 1, 0.8)
@export var sun_strength := 0.75
@export var ambient := Color(0.215, 0.215, 0.215)
@export var has_water := false
@export var water_y := 0.0
## Below this height the truck is out of the track and the race restarts.
@export var lowest_y := 0.0
@export var finish_half_width := 2.5

@onready var start: Marker3D = $Start
@onready var finish: Marker3D = $Finish

var bottles: Array[NitroBottle] = []
var spots: Array[CameraSpot] = []
var triggers: Array[TouchTrigger] = []


func _ready() -> void:
	RenderingServer.global_shader_parameter_set(&"mtn_sun", Color(sun_color.r * sun_strength, sun_color.g * sun_strength, sun_color.b * sun_strength))
	RenderingServer.global_shader_parameter_set(&"mtn_ambient", ambient)
	for n in find_children("*", "Node3D", true, false):
		if n is NitroBottle:
			bottles.append(n)
		elif n is CameraSpot:
			spots.append(n)
		elif n is TouchTrigger:
			triggers.append(n)


func length() -> float:
	return maxf(1.0, finish.global_position.x - start.global_position.x)


func progress(x: float) -> float:
	return (x - start.global_position.x) / length()
